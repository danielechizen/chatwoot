class Rustdesk::ClientSetupScripts
  def initialize(setting)
    @config = Rustdesk::ClientConfig.new(setting).plaintext
  end

  def windows
    <<~POWERSHELL
      $ErrorActionPreference = 'Stop'
      $rustdeskConfig = #{powershell_quote(@config)}

      if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
        exit
      }

      $headers = @{ 'User-Agent' = 'LeafAgent-RustDesk-Setup' }
      $release = Invoke-RestMethod -Headers $headers -Uri 'https://api.github.com/repos/rustdesk/rustdesk/releases/latest'
      $asset = $release.assets | Where-Object { $_.name -match 'x86_64\\.exe$' } | Select-Object -First 1
      if (-not $asset) {
        throw 'RustDesk Windows installer was not found.'
      }

      $installer = Join-Path $env:TEMP 'rustdesk-setup.exe'
      Invoke-WebRequest -Headers $headers -Uri $asset.browser_download_url -OutFile $installer
      Start-Process $installer -ArgumentList '--silent-install' -Wait
      Start-Sleep -Seconds 15

      $rustdesk = Join-Path $env:ProgramFiles 'RustDesk\\rustdesk.exe'
      if (-not (Test-Path $rustdesk)) {
        throw 'RustDesk was not installed.'
      }

      & $rustdesk --config $rustdeskConfig
      $rustdeskId = & $rustdesk --get-id
      Write-Output 'RustDesk is installed and pointed at the support server.'
      Write-Output "RustDesk ID: $rustdeskId"
      Write-Output 'Send this ID and the one-time password shown in RustDesk to the agent.'
    POWERSHELL
  end

  def linux
    <<~BASH
      #!/bin/bash
      set -euo pipefail

      if [[ $EUID -ne 0 ]]; then
        echo "Run this script as root."
        exit 1
      fi

      rustdesk_config=#{bash_quote(@config)}
      api_json=$(curl -fsSL -H 'User-Agent: LeafAgent-RustDesk-Setup' https://api.github.com/repos/rustdesk/rustdesk/releases/latest)
      arch=$(uname -m)
      if [[ "$arch" == "aarch64" || "$arch" == "arm64" ]]; then
        package_pattern='aarch64.deb'
        rpm_pattern='aarch64.rpm'
      else
        package_pattern='x86_64.deb'
        rpm_pattern='x86_64.rpm'
      fi

      if command -v apt-get >/dev/null 2>&1; then
        download_url=$(printf '%s' "$api_json" | grep -o 'https://github.com/rustdesk/rustdesk/releases/download/[^"]*'"${package_pattern}" | head -n 1)
        curl -fsSL "$download_url" -o /tmp/rustdesk-setup.deb
        apt-get install -fy /tmp/rustdesk-setup.deb
      elif command -v yum >/dev/null 2>&1; then
        download_url=$(printf '%s' "$api_json" | grep -o 'https://github.com/rustdesk/rustdesk/releases/download/[^"]*'"${rpm_pattern}" | head -n 1)
        curl -fsSL "$download_url" -o /tmp/rustdesk-setup.rpm
        yum localinstall -y /tmp/rustdesk-setup.rpm
      else
        echo "Unsupported Linux distribution."
        exit 1
      fi

      rustdesk --config "$rustdesk_config"
      systemctl restart rustdesk || true
      rustdesk_id=$(rustdesk --get-id)
      echo "RustDesk is installed and pointed at the support server."
      echo "RustDesk ID: $rustdesk_id"
      echo "Send this ID and the one-time password shown in RustDesk to the agent."
    BASH
  end

  def macos
    <<~BASH
      #!/bin/bash
      set -euo pipefail

      if [[ $EUID -ne 0 ]]; then
        exec sudo bash "$0" "$@"
      fi

      rustdesk_config=#{bash_quote(@config)}
      api_json=$(curl -fsSL -H 'User-Agent: LeafAgent-RustDesk-Setup' https://api.github.com/repos/rustdesk/rustdesk/releases/latest)
      if [[ $(uname -m) == 'arm64' ]]; then
        dmg_pattern='aarch64.dmg'
      else
        dmg_pattern='x86_64.dmg'
      fi

      download_url=$(printf '%s' "$api_json" | grep -o 'https://github.com/rustdesk/rustdesk/releases/download/[^"]*'"${dmg_pattern}" | head -n 1)
      curl -fsSL "$download_url" -o /tmp/rustdesk-setup.dmg
      mount_point="/Volumes/RustDeskSetup"
      hdiutil attach /tmp/rustdesk-setup.dmg -mountpoint "$mount_point" -nobrowse
      cp -R "$mount_point/RustDesk.app" /Applications/
      hdiutil detach "$mount_point"

      rustdesk_bin="/Applications/RustDesk.app/Contents/MacOS/RustDesk"
      "$rustdesk_bin" --config "$rustdesk_config"
      rustdesk_id=$("$rustdesk_bin" --get-id)
      echo "RustDesk is installed and pointed at the support server."
      echo "RustDesk ID: $rustdesk_id"
      echo "Send this ID and the one-time password shown in RustDesk to the agent."
      open -n /Applications/RustDesk.app
    BASH
  end

  private

  def powershell_quote(value)
    "'#{value.gsub("'", "''")}'"
  end

  def bash_quote(value)
    "'#{value.gsub("'", %q('"'"'))}'"
  end
end
