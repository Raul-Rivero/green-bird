# Coastal


https://github.com/user-attachments/assets/412e5e05-0090-4e26-bdad-bed5cccd3772


An offline-first iPhone app for people who find marine life on South Florida's
coast. Photograph it, identify it, see what to do and who to call, and log the
sighting. Everything works without signal; reports upload when it returns.

A solo portfolio project, not affiliated with any agency or organization.

**Built with:** SwiftUI, SwiftData, Liquid Glass (iOS 26), Swift Package Manager,
and optional Supabase (Postgres, Auth, Storage).

## Run it

Requires Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
cp Coastal/Config/Secrets.example.xcconfig Coastal/Config/Secrets.xcconfig
xcodegen generate
open Coastal.xcodeproj
```

This starts in **demo mode**: sample profile and tasks, no account needed.
Reports are saved on the device and not sent anywhere.

## Guidance content

Species and protocols are summarized from official sources, listed in
[docs/SOURCES.md](docs/SOURCES.md). They have not been reviewed by a marine
expert. In a real emergency, call FWC Wildlife Alert: 888-404-3922.

## Optional: connect Supabase

Only needed to show real sign-in and syncing. See
[supabase/README.md](supabase/README.md).
