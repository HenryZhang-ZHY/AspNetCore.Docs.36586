# Content Negotiation Proof

This project demonstrates the default content negotiation behavior of ASP.NET Core when serving requests from a browser (or requests that look like a browser).

## Problem Description
By default, ASP.NET Core:
1. Detects browser requests.
2. Ignores the `Accept` header if it's considered a browser request (often indicated by `*/*` in Accept).
3. Falls back to the unregistered/default formatting logic, which usually means picking the **first** formatter that can handle the return type.

For a controller action returning `string`, the `StringOutputFormatter` is registered *before* the JSON formatter. Because `StringOutputFormatter` can handle `string`, it formats the response as `text/plain`, even if the browser requested `application/json`.

## Supported Frameworks
- .NET 5.0
- .NET 6.0
- .NET 7.0
- .NET 8.0

## How to Verify
Run the `verify.ps1` PowerShell script. It works for the .NET SDKs/Runtimes you have installed.

```powershell
./verify.ps1
```

By default it verifies and runs for `net8.0`. You can edit the parameters in `verify.ps1` to run checking for other versions:

```powershell
param (
    [string[]]$Frameworks = @("net5.0", "net6.0", "net7.0", "net8.0")
)
```

## Structure
- `Program.cs`: Uses the classic `Startup` class pattern to ensure compatibility across .NET 5/6/7/8.
- `Controllers/DataController.cs`: The controller returning a `string`.
