{
  pkgs,
  isProxmox ? false,
  ...
}:
let
  defaultTarget = if isProxmox then "proxmox-lxc" else "nixos-lxc";

  nixcli = pkgs.writeShellApplication {
    name = "nixcli";
    runtimeInputs = with pkgs; [
      coreutils
      findutils
      git
      nh
      nix
      nix-output-monitor
      nvd
    ];
    text = ''
      VERSION="1.0.0"
      REPO_DIR="''${NIXOS_DIR:-''${NH_FLAKE:-$HOME/nixos-lxc}}"
      DEFAULT_TARGET="${defaultTarget}"
      TARGET="''${NIXOS_LXC_TARGET:-$DEFAULT_TARGET}"
      NH_ARGS=()

      print_help() {
        cat <<EOF
      nixos-lxc CLI Utility (nixcli) -- version $VERSION

      Usage: nixcli [command] [options]

      Commands:
        cleanup [keep]          - Clean up old generations. Optionally pass number to keep.
        list-gens               - List user and system generations.
        rebuild                 - Rebuild and switch the NixOS configuration.
        rebuild-boot            - Rebuild and set as boot default (activates on next restart).
        update                  - Update flake inputs and rebuild the system.
        help                    - Show this help message.

      Options for rebuild, rebuild-boot, and update:
        --dry, -n               - Show what would be done without doing it
        --ask, -a               - Ask for confirmation before proceeding
        --cores N               - Limit build to N cores
        --verbose, -v           - Show verbose output
        --no-nom                - Disable nix-output-monitor output
        --hostname, --host, -H  - Flake output name (default: $DEFAULT_TARGET)

      Environment variables:
        NIXOS_DIR / NH_FLAKE    - Path to flake repo (default: ~/nixos-lxc)
        NIXOS_LXC_TARGET        - Default flake output (default: $DEFAULT_TARGET)
      EOF
      }

      verify_repo() {
        if [ ! -f "$REPO_DIR/flake.nix" ]; then
          if [ -z "''${NIXOS_DIR:-}" ] && [ -z "''${NH_FLAKE:-}" ] && [ -f "/etc/nixos/flake.nix" ]; then
            REPO_DIR="/etc/nixos"
          else
            echo "Error: flake.nix not found at $REPO_DIR" >&2
            echo "Set NIXOS_DIR or NH_FLAKE if your repository lives elsewhere." >&2
            exit 1
          fi
        fi
      }

      parse_nh_args() {
        NH_ARGS=()
        local options_selected=()
        shift

        while [ "$#" -gt 0 ]; do
          case "$1" in
            --dry | -n)
              NH_ARGS+=(--dry)
              options_selected+=("dry run mode")
              shift
              ;;
            --ask | -a)
              NH_ARGS+=(--ask)
              options_selected+=("confirmation prompts enabled")
              shift
              ;;
            --cores)
              if [ "$#" -ge 2 ] && [[ "$2" =~ ^[0-9]+$ ]]; then
                NH_ARGS+=(-- --cores "$2")
                options_selected+=("limited to $2 CPU cores")
                shift 2
              else
                echo "Error: --cores requires a numeric argument" >&2
                exit 1
              fi
              ;;
            --verbose | -v)
              NH_ARGS+=(--verbose)
              options_selected+=("verbose output enabled")
              shift
              ;;
            --no-nom)
              NH_ARGS+=(--no-nom)
              options_selected+=("nix-output-monitor disabled")
              shift
              ;;
            --hostname | --host | -H)
              if [ "$#" -ge 2 ] && [ -n "$2" ]; then
                TARGET="$2"
                options_selected+=("target flake output: $2")
                shift 2
              else
                echo "Error: $1 requires a flake output name" >&2
                exit 1
              fi
              ;;
            --)
              shift
              NH_ARGS+=(-- "$@")
              options_selected+=("additional arguments: $*")
              break
              ;;
            -*)
              echo "Warning: Unknown flag '$1' - passing through to nh" >&2
              NH_ARGS+=("$1")
              options_selected+=("flag '$1' passed through")
              shift
              ;;
            *)
              echo "Error: Unexpected argument '$1'" >&2
              exit 1
              ;;
          esac
        done

        if [ ''${#options_selected[@]} -gt 0 ]; then
          echo "Options selected:"
          local option
          for option in "''${options_selected[@]}"; do
            echo "  * $option"
          done
          echo
        fi
      }

      if [ "$#" -eq 0 ]; then
        print_help
        exit 0
      fi

      case "$1" in
        cleanup)
          keep_count="''${2:-}"
          if [ -n "$keep_count" ] && ! [[ "$keep_count" =~ ^[0-9]+$ ]]; then
            echo "Error: keep count must be a non-negative integer, got '$keep_count'" >&2
            exit 1
          fi

          if [ -z "$keep_count" ]; then
            echo "Warning! This will remove old generations of your system."
            read -r -p "How many generations to keep (default: all)? " keep_count
          fi

          if [ -z "$keep_count" ]; then
            read -r -p "This will remove all but the current generation. Continue (y/N)? " -n 1 reply
            echo
            if [[ "$reply" =~ ^[Yy]$ ]]; then
              nh clean all -v
            else
              echo "Cleanup cancelled."
              exit 0
            fi
          else
            if ! [[ "$keep_count" =~ ^[0-9]+$ ]]; then
              echo "Error: keep count must be a non-negative integer, got '$keep_count'" >&2
              exit 1
            fi
            read -r -p "This will keep the last $keep_count generations. Continue (y/N)? " -n 1 reply
            echo
            if [[ "$reply" =~ ^[Yy]$ ]]; then
              nh clean all -k "$keep_count" -v
            else
              echo "Cleanup cancelled."
              exit 0
            fi
          fi

          log_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/nixcli/cleanup-logs"
          mkdir -p "$log_dir"
          log_file="$log_dir/nixcli-cleanup-$(date +%Y-%m-%d_%H-%M-%S).log"
          echo "Cleanup completed at $(date -Iseconds)" >> "$log_file"
          find "$log_dir" -type f -mtime +3 -name "*.log" -delete >> "$log_file" 2>&1 || true
          echo "Cleanup logged to $log_file"
          ;;
        help | -h | --help)
          print_help
          ;;
        list-gens)
          echo "--- User Generations ---"
          nix-env --list-generations || echo "Could not list user generations."
          echo ""
          echo "--- System Generations ---"
          nix profile history --profile /nix/var/nix/profiles/system || echo "Could not list system generations."
          ;;
        rebuild)
          verify_repo
          parse_nh_args "$@"

          echo "Starting NixOS rebuild from $REPO_DIR (target: $TARGET)"
          if nh os switch "$REPO_DIR" --diff always --hostname "$TARGET" "''${NH_ARGS[@]}"; then
            echo "Rebuild finished successfully"
          else
            echo "Rebuild failed" >&2
            exit 1
          fi
          ;;
        rebuild-boot)
          verify_repo
          parse_nh_args "$@"

          echo "Starting NixOS rebuild (boot) from $REPO_DIR (target: $TARGET)"
          echo "Note: Configuration will be activated on next reboot"
          if nh os boot "$REPO_DIR" --diff always --hostname "$TARGET" "''${NH_ARGS[@]}"; then
            echo "Rebuild-boot finished successfully"
            echo "New configuration set as boot default - restart to activate"
          else
            echo "Rebuild-boot failed" >&2
            exit 1
          fi
          ;;
        update)
          verify_repo
          parse_nh_args "$@"

          echo "Updating flake and rebuilding system from $REPO_DIR (target: $TARGET)"
          if nh os switch "$REPO_DIR" --diff always --hostname "$TARGET" --update "''${NH_ARGS[@]}"; then
            echo "Update and rebuild finished successfully"
          else
            echo "Update and rebuild failed" >&2
            exit 1
          fi
          ;;
        *)
          echo "Error: Unknown command '$1'" >&2
          echo
          print_help
          exit 1
          ;;
      esac
    '';
  };
in
{
  environment.systemPackages = [ nixcli ];
}
