{ ... }:

{
  services.udev.extraRules = ''
    # Internal non-rotational NVMe / eMMC: let hardware queuing handle ordering
    ACTION=="add|change", SUBSYSTEM=="block", KERNEL=="nvme[0-9]*|mmcblk[0-9]*", \
      ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="none"

    # Any USB block disk: bfq helps keep interactive I/O responsive on flash drives
    ACTION=="add|change", SUBSYSTEM=="block", KERNEL=="sd[a-z]", ENV{ID_BUS}=="usb", \
      ATTR{queue/scheduler}="mq-deadline", ATTR{queue/read_ahead_kb}="1024"

    # LUKS dm-crypt volumes (works regardless of which underlying USB stick is unlocked)
    ACTION=="add|change", SUBSYSTEM=="block", KERNEL=="dm-[0-9]*", ENV{DM_UUID}=="CRYPT-*", \
      ATTR{queue/read_ahead_kb}="1024"

    # Optional Ghost Mode: hide non-removable host block disks from udisks desktop UIs
    # ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", ATTR{removable}=="0", ENV{UDISKS_IGNORE}="1"
  '';
}
