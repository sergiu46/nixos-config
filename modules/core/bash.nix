{
  pkgs,
  userVars,
  ...
}:

{
  programs.bash = {
    shellAliases = {
      # SYSTEM BUILD
      check = "${pkgs.time}/bin/time -f 'Duration: %E' nixos-rebuild build --flake $HOME/${userVars.nixosConfigDir}#$(hostname)";
      switch = "${pkgs.time}/bin/time -f 'Duration: %E' sudo nixos-rebuild switch --flake $HOME/${userVars.nixosConfigDir}#$(hostname)";
      boot = "${pkgs.time}/bin/time -f 'Duration: %E' sudo nixos-rebuild boot --flake $HOME/${userVars.nixosConfigDir}#$(hostname)";

      update = ''
        sudo -v && \
        cd $HOME/${userVars.nixosConfigDir} && \
        ${pkgs.time}/bin/time -f "Total Duration: %E" bash -c '
          git pull && \
          nix flake update && \
          git add flake.lock && \
          sudo nixos-rebuild boot --flake .#$(hostname) && \
          git commit -m "Manual Update" && \
          git push
        '
      '';

      favorites = "gsettings get org.gnome.shell favorite-apps";
    };

    interactiveShellInit = ''
      clean() {
        local val="''${1:-1}"
        local gc_arg
        if [ "$val" = "0" ] || [ "$val" = "0d" ]; then
          gc_arg="-d"
        else
          local days="''${val%d}d"
          gc_arg="--delete-older-than $days"
        fi

        ${pkgs.time}/bin/time -f 'Duration: %E' sudo bash -c "
          sudo -u \$(logname) nix-collect-garbage $gc_arg && \
          nix-collect-garbage $gc_arg && \
          nix store optimise && \
          /run/current-system/bin/switch-to-configuration boot && \
          command -v flatpak &> /dev/null && flatpak uninstall --unused -y || true
        "
      }

      format-btrfs() {
        lsblk -pn -o NAME,SIZE,TYPE,FSTYPE,LABEL | grep part
        read -p "Target device for Btrfs: " dev
        read -p "Enter Config Name (e.g., Latitude-NIX): " name
        [ -b "$dev" ] && \
        read -p "REALLY wipe $dev and label it '$name'? (y/n): " CONFIRM && \
        [ "$CONFIRM" == "y" ] && \
        sudo mkfs.btrfs -L "$name" -f "$dev" && \
        sudo mount "$dev" /mnt && \
        sudo btrfs subvolume create /mnt/@ && \
        sudo btrfs subvolume create /mnt/@home && \
        sudo btrfs subvolume create /mnt/@nix && \
        sudo umount /mnt && \
        echo "Btrfs $name initialized."
      }

      mount-btrfs() {
        read -p "Enter Config Name to mount: " name
        sudo mkdir -p /mnt && \
        sudo mount -t btrfs -o subvol=@,${userVars.btrfs.optsString} /dev/disk/by-label/"$name" /mnt && \
        sudo mkdir -p /mnt/{home,nix,boot} && \
        sudo mount -t btrfs -o subvol=@home,${userVars.btrfs.optsString} /dev/disk/by-label/"$name" /mnt/home && \
        sudo mount -t btrfs -o subvol=@nix,${userVars.btrfs.optsString} /dev/disk/by-label/"$name" /mnt/nix
        echo "Btrfs $name mounted."
      }

      format-portable() {
        lsblk -pn -o NAME,SIZE,TYPE,FSTYPE,LABEL | grep -E "part|disk"
        echo ""

        read -p "Target BOOT partition (e.g., /dev/sda3): " dev_boot
        read -p "Target ROOT partition (e.g., /dev/sda4): " dev_root
        read -p "Enter Config Name: " name

        local efi_name=$(echo "''${name:0:2}''${name: -2}" | tr '[:lower:]' '[:upper:]')EFI
        local root_name="$name"

        if [ -b "$dev_boot" ] && [ -b "$dev_root" ]; then
          echo "--------------------------------------------------"
          echo "PREPARING DRIVE FOR: $name"
          echo "BOOT: $dev_boot -> FAT32 (Label: $efi_name, Flags: hidden)"
          echo "ROOT: $dev_root -> LUKS2 -> F2FS (Label: $root_name)"
          echo "--------------------------------------------------"
          read -p "REALLY wipe these partitions? (y/n): " CONFIRM

          if [ "''${CONFIRM,,}" == "y" ]; then

            # Umount drives if they are mounted
            sudo umount -l "$dev_boot" "$dev_root" 2>/dev/null || true
            local m
            for m in $(lsblk -nrpo NAME,TYPE "$dev_root" | awk '$2=="crypt"{print $1}'); do
              sudo umount -A "$m" 2>/dev/null || true
              sudo cryptsetup close "$m"
            done


            echo "Formatting Boot partition as FAT32..."
            sudo mkfs.fat -F 32 -n "$efi_name" "$dev_boot"

            local disk=$(echo "$dev_boot" | sed 's/[0-9]*$//')
            local part_num=$(echo "$dev_boot" | grep -o '[0-9]*$')

            # Apply the hidden flag
            sudo parted -s "$disk" set "$part_num" esp off
            sudo parted -s "$disk" set "$part_num" msftres on
            sudo parted -s "$disk" set "$part_num" hidden on
            sudo parted -s "$disk" set "$part_num" no_automount on

            # Hide the Ventoy EFI partition on this disk
            local dev_vtoy=$(lsblk -prno NAME,LABEL "$disk" | awk '$2=="VTOYEFI"{print $1}')
            if [ -n "$dev_vtoy" ]; then
              local vtoy_num=$(lsblk -no PARTN "$dev_vtoy")
              sudo parted -s "$disk" set "$vtoy_num" msftres on
              sudo parted -s "$disk" set "$vtoy_num" hidden on
              sudo parted -s "$disk" set "$vtoy_num" no_automount on
            fi

            echo "Encrypting Root partition (LUKS2, AES-256-XTS, 4K sectors)..."
            sudo cryptsetup luksFormat \
              --type luks2 \
              --cipher aes-xts-plain64 \
              --key-size 512 \
              --hash sha256 \
              --sector-size 4096 \
              --label "''${name}-CRYPT" \
              "$dev_root"

            echo "Opening encrypted container..."
            sudo cryptsetup open --perf-no_read_workqueue --perf-no_write_workqueue "$dev_root" "$name"  

            echo "Formatting Root partition as F2FS..."
            sudo mkfs.f2fs -f -l "$root_name" -s 2 -o 10 -t 0 \
              -O extra_attr,inode_checksum,sb_checksum,compression "/dev/mapper/$name"

            sudo cryptsetup close "$name"

            echo "--------------------------------------------------"
            echo "Success! You can now run: mount-portable (select $name)"
          else
            echo "Aborted. Nothing was changed."
          fi
        else
          echo "Error: Partition devices not found. Check your paths."
        fi
      }

      mount-portable() {
        read -p "Enter Config Name to mount: " name
        local efi_name=$(echo "''${name:0:2}''${name: -2}" | tr '[:lower:]' '[:upper:]')EFI

        # Umount EFI
        sudo umount -A /dev/disk/by-label/"$efi_name" 2>/dev/null || true
        # Close the container if it is open, whatever its mapper name is
        local mapper
        for mapper in $(lsblk -nrpo NAME,TYPE "$(readlink -f /dev/disk/by-label/"''${name}-CRYPT")" 2>/dev/null | awk '$2=="crypt"{print $1}'); do
          sudo umount -A "$mapper" 2>/dev/null || true
          sudo cryptsetup close "$mapper"
        done

        sudo mkdir -p /mnt
        sudo cryptsetup open --perf-no_read_workqueue --perf-no_write_workqueue \
          /dev/disk/by-label/"''${name}-CRYPT" "$name" && \
        sudo mount -t f2fs -o ${userVars.f2fs.optsString} /dev/mapper/"$name" /mnt && \

        sudo mkdir -p /mnt/boot && {
          local dev_path=$(readlink -f /dev/disk/by-label/"$efi_name")
          local parent_disk=$(lsblk -no pkname "$dev_path")
          local part_num=$(lsblk -no PARTN "$dev_path")

          sudo parted -s /dev/"$parent_disk" set "$part_num" esp on >/dev/null 2>&1
          sudo mount /dev/disk/by-label/"$efi_name" /mnt/boot && \
          echo "Enabled ACTIVE ESP flag, unlocked, and mounted $name."
          echo "You can now run: install-nixos (select $name)"
        }
      }

      umount-nixos() {
        if [ "$EUID" -ne 0 ]; then
          sudo bash -c "$(declare -f umount-nixos); umount-nixos"
          return
        fi
        if findmnt /mnt/boot > /dev/null; then
          local dev_path=$(findmnt -vno SOURCE /mnt/boot)
          local parent_disk=$(lsblk -no pkname "$dev_path")
          local part_num=$(lsblk -no PARTN "$dev_path")
          umount /mnt/boot

          fsck.fat -a -w -v "$dev_path" >/dev/null 2>&1 || true
          parted -s /dev/"$parent_disk" set "$part_num" esp off >/dev/null 2>&1
          parted -s /dev/"$parent_disk" set "$part_num" msftres on >/dev/null 2>&1
          parted -s /dev/"$parent_disk" set "$part_num" hidden on >/dev/null 2>&1
          parted -s /dev/"$parent_disk" set "$part_num" no_automount on >/dev/null 2>&1

          echo "EFI partition unmounted and hidden."
        fi

        local root_src=$(findmnt -vno SOURCE /mnt 2>/dev/null)
        umount /mnt 2>/dev/null

        if [[ "$root_src" == /dev/mapper/* ]]; then
          cryptsetup close "$(basename "$root_src")"
          echo "Closed encrypted container."
        fi
      }

      install-nixos() {
        read -p "Enter config name: " name
        local user=$(logname)
        sudo bash -c "
          HOME=/root /run/current-system/sw/bin/time -f 'Duration: %E' \
          nixos-install --flake /home/$user/${userVars.nixosConfigDir}#$name --no-root-passwd
          $(declare -f umount-nixos); umount-nixos
        "
      }

      gnome-reset() {
        echo "Cleaning GNOME user settings and caches..."
        dconf reset -f /
        rm -rf ~/.config/dconf/user
        rm -rf ~/.cache/gnome-shell/*
        rm -rf ~/.local/share/gnome-shell/notifications
      }
    '';
  };
}
