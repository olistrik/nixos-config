let
  btrfsMountOptions = [
    "compress=zstd"
    "noatime"
  ];
in
{
  disko.devices = {
    disk.main = {
      type = "disk";
      device = "/dev/disk/by-id/nvme-HFM512GDHTNG-8710B_FJ05N40891100560H";
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            size = "1G";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot/efi";
              mountOptions = [ "umask=0077" ];
            };
          };

          luks = {
            size = "100%";
            type = "8309";
            content = {
              type = "luks";
              name = "cryptroot";
              extraFormatArgs = [
                "--type"
                "luks2"
              ];
              settings = {
                allowDiscards = true;
                # Measure the volume key into PCR 15 so TPM policies can
                # require that cryptroot was actually unlocked.
                crypttabExtraOpts = [ "tpm2-measure-pcr=yes" ];
              };
              content = {
                type = "lvm_pv";
                vg = "kvasir";
              };
            };
          };
        };
      };
    };

    # Second 512GB drive: LUKS only (no ESP), a second PV in the kvasir VG.
    # Same passphrase as cryptroot, so the initrd's passphrase cache unlocks both.
    disk.second = {
      type = "disk";
      device = "/dev/disk/by-id/nvme-SAMSUNG_MZALQ512HALU-000L1_S4YCNF0N947295";
      content = {
        type = "gpt";
        partitions = {
          luks = {
            size = "100%";
            type = "8309";
            content = {
              type = "luks";
              name = "cryptroot2";
              extraFormatArgs = [
                "--type"
                "luks2"
              ];
              settings = {
                allowDiscards = true;
                crypttabExtraOpts = [ "tpm2-measure-pcr=yes" ];
              };
              content = {
                type = "lvm_pv";
                vg = "kvasir";
              };
            };
          };
        };
      };
    };

    lvm_vg.kvasir = {
      type = "lvm_vg";
      lvs = {
        # Plain swap, striped across both PVs (24G each), encrypted by the
        # cryptroots. Hibernation is disabled (it was crashing), so this is
        # deliberately not a resumeDevice.
        swap = {
          size = "48G";
          extraArgs = [
            "-i"
            "2"
          ];
          content.type = "swap";
        };

        # Second btrfs member, on the second disk. Added to the filesystem
        # below via mkfs args; it has no content of its own.
        system2 = {
          size = "100%FREE";
        };

        system = {
          # Sized to match system2 (the rest of PV1 after its 24G swap stripe).
          size = "451G";
          content = {
            type = "btrfs";
            # raid0 data across system+system2, raid1 metadata.
            extraArgs = [
              "-f"
              "-d"
              "raid0"
              "-m"
              "raid1"
              "/dev/kvasir/system2"
            ];

            # Remember whether this invocation created the filesystem so a
            # missing blank snapshot can never be recreated from a live system.
            preCreateHook = ''
              if blkid "$device" -o export | grep -q '^TYPE=btrfs$'; then
                filesystem_existed=1
              else
                filesystem_existed=0
              fi
            '';
            postCreateHook = ''
              if test "$filesystem_existed" = 0; then
                btrfs_root="$(mktemp -d)"
                mount "$device" "$btrfs_root" -o subvolid=5
                trap 'umount "$btrfs_root"; rmdir "$btrfs_root"' EXIT

                btrfs subvolume snapshot -r "$btrfs_root/@root" "$btrfs_root/@root-blank"
                btrfs subvolume snapshot -r "$btrfs_root/@home" "$btrfs_root/@home-blank"
              fi
            '';
            subvolumes = {
              "@root" = {
                mountpoint = "/";
                mountOptions = btrfsMountOptions;
              };
              "@nix" = {
                mountpoint = "/nix";
                mountOptions = btrfsMountOptions;
              };
              "@home" = {
                mountpoint = "/home";
                mountOptions = btrfsMountOptions;
              };
              "@persist" = {
                mountpoint = "/persist";
                mountOptions = btrfsMountOptions;
              };
            };
          };
        };
      };
    };
  };
}
