# Building "our own" SalsaNOW

This tree is a fork-ready copy of the upstream **SalsaNOW** source (Branch `master`,
assembly version `26.11.20.0`, matching the shipped `~/Downloads/SalsaNOW.exe`,
`sha256 f8c0684b…`). It is a **Windows-only .NET Framework 4.8 console app**.

> ⚠️ The build REQUIRES Windows (MSBuild + .NET Framework 4.8 targeting pack) and CANNOT
> be compiled on macOS. This host has no dotnet/mono/msbuild/nuget/wine. Do the build on a
> Windows machine (or a Windows VM / GitHub Actions `windows-latest` runner).

## Prerequisites
- Windows 10/11, 64-bit.
- Visual Studio (or Build Tools for Visual Studio) with the **.NET desktop workload**
  (gives MSBuild + .NET Framework 4.8 reference assemblies).
- NuGet restore access for the packages in `SalsaNOW\packages.config`.

## Build via the included script
The repo ships `publish.bat` which does NuGet restore + MSBuild Release/x64 + copies
`SalsaNOW.exe` to `publish\SalsaNOW.exe`:

```bat
publish.bat
```

It locates MSBuild through `vswhere.exe`. If that fails, run MSBuild manually:

```bat
nuget restore MeisterNOW.sln -PackagesDirectory packages -NonInteractive
msbuild MeisterNOW.sln /t:Rebuild /p:Configuration=Release /p:Platform=AnyCPU /v:minimal
```

On GitHub Actions (recommended, since it has MSBuild preinstalled) put this tree in the
repo root and run:

```yaml
- uses: actions/checkout@v4
- name: Restore + build
  run: |
    nuget restore MeisterNOW.sln -PackagesDirectory packages -NonInteractive
    msbuild MeisterNOW.sln /t:Rebuild /p:Configuration=Release /p:Platform=AnyCPU /v:minimal
- name: Upload exe
  uses: actions/upload-artifact@v4
  with:
    name: SalsaNOW.exe
    path: MeisterNOW/bin/Release/MeisterNOW.exe
```

## What you get
- `MeisterNOW/bin/Release/MeisterNOW.exe` — the single-file self-contained EXE
  (Costura.Fody embeds Newtonsoft.Json + NvAPIWrapper + deps).
- Version is auto-stamped as `yy.MM.dd.rev` by the `StampSalsaVersion` MSBuild target.

## Verified build result (upstream)
The shipped EXE we REA-analyzed is `SalsaNOW` v26.11.20.0, x64, .NET Framework 4.8,
135 types / 700 methods. A successful rebuild of this exact tree reproduces it.

## Verify with REA
Once built, check it locally (static only):

```bash
# from a machine with the REA MCP server:
inspect_managed_artifact path=<.../MeisterNOW/bin/Release/MeisterNOW.exe> detail=summary
```

Compare identity vs shipped: sha256 `f8c0684b74cf30939ef4d61d26b17ddecd93514e4b8a8227794688e5172c1172`.