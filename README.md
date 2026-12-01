# Employee Management System

A small, self-contained employee directory built with HTML, CSS and JavaScript — no internet or CDN needed.

**Features:** add, edit, delete, search, filter by job title and sort employees · live stats · light/dark theme · responsive layout for phones · inline validation · toast notifications · shared data when opened through the laptop server.

## Open it on this laptop

Double-click `index.html`, or double-click **`START-SERVER.bat`** and open the address it prints (for example `http://localhost:8123`).

## Open it from your phone

Your phone is the hotspot, so the laptop must be connected to **the phone's Wi-Fi hotspot**. Both devices are then on the same network, and the phone can reach the laptop through the laptop's Wi-Fi address.

### Steps

1. Turn on the phone's hotspot and connect this laptop to that Wi-Fi network.
2. Double-click **`START-SERVER.bat`** in this folder.
   - Approve the Windows security prompt — it adds a firewall rule for port `8123` so your phone is allowed to connect.
   - Keep the window open while you use the site. Press `Ctrl+C` in it to stop the server.
3. The window prints the addresses, for example:

   ```
   http://10.46.43.252:8123    [Wi-Fi]
   ```

4. On the phone, open that **exact** URL (including `:8123`) in a browser. Use the address labelled `[Wi-Fi]` — that is the one on the hotspot network.

> The IP address can change when you reconnect to the hotspot. If it stops working, restart the launcher and copy the newly printed address.

### If the phone cannot connect

- **Make sure the laptop is on the phone's hotspot**, not a different Wi-Fi network or Ethernet. Check with `ipconfig` in Command Prompt: the Wi-Fi adapter should show an address like `10.x.x.x` or `192.168.x.x`.
- **Turn off hotspot client/AP isolation.** Some phones have an option such as *"Allow clients to connect to each other"*, *"LAN isolation"* or *"Block private network"* in hotspot settings. Client-to-client traffic must be allowed; otherwise devices on the hotspot cannot see each other.
- **Set the Wi-Fi network profile to Private:** Windows Settings → Wi-Fi → connected hotspot → *Network profile type* → **Private**. The launcher adds a firewall rule for both Private and Public profiles, so this is usually only needed if the rule was skipped.
- **Manual firewall rule** (only if the automatic prompt failed): open PowerShell **as Administrator** and run:

  ```powershell
  New-NetFirewallRule -DisplayName "Employee Manager (TCP 8123)" -Direction Inbound -Protocol TCP -LocalPort 8123 -Action Allow
  ```

- **Check the port:** if `8123` is taken by another app, run `.\start-server.ps1 -Port 8124` in PowerShell from this folder and use `http://<laptop-ip>:8124` on the phone.
- **Type the URL in the address bar** — searching for it in a search engine will not work.

### Data note

- Opening `index.html` directly (`file://`) stores employees in that browser's local storage only.
- Opening the site through the laptop server (`http://<laptop-ip>:8123`) uses `employees.json` on the laptop, so the phone and laptop see the **same** list. Changes are also mirrored to each browser's local storage, so the list still works if the server is off.

## Original demo

https://sauravhathi.github.io/employee-management-system/
