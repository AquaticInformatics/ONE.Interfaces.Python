
$ErrorActionPreference = "Stop"

# Use the py launcher: bare 'python' can resolve to Python 2, which produces a py2-tagged wheel
# and a GNU-format sdist that pip and PyPI reject
py -3 -c "import sys; sys.exit(0 if sys.version_info >= (3, 8) else 1)"
if ($LASTEXITCODE -ne 0) { throw "Python 3.8 or later is required ('py -3' failed or is older than 3.8)" }

py -3 -c "import setuptools, wheel" 2>$null
if ($LASTEXITCODE -ne 0) { throw "setuptools and wheel are required. Run: py -3 -m pip install setuptools wheel" }

# protoc 29.6 generates code for the protobuf 5.29.6 runtime (fixes CVE-2026-0994).
# Keep this version in sync with the protobuf requirement in python/setup.py.
$ProtocVersion = "29.6"
$ProtocSha256 = "1EBD7C87BAFFB9F1C47169B640872BF5FB1E4408079C691AF527BE9561D8F6F7"
$ProtocDir = "./protoc-$ProtocVersion"
if (-not (Test-Path "$ProtocDir/bin/protoc.exe")) {
    Invoke-WebRequest "https://github.com/protocolbuffers/protobuf/releases/download/v$ProtocVersion/protoc-$ProtocVersion-win64.zip" -OutFile "$ProtocDir.zip"
    $actualSha256 = (Get-FileHash "$ProtocDir.zip" -Algorithm SHA256).Hash
    if ($actualSha256 -ne $ProtocSha256) {
        Remove-Item "$ProtocDir.zip"
        throw "protoc $ProtocVersion zip SHA-256 mismatch. Expected $ProtocSha256 but got $actualSha256."
    }
    Expand-Archive "$ProtocDir.zip" -DestinationPath $ProtocDir -Force
    Remove-Item "$ProtocDir.zip"
}

$ProtoFlat = "./protoc_flat"
$ProtoOut = "./protoc_out"
Remove-Item -Recurse -Force $ProtoFlat, $ProtoOut -ErrorAction SilentlyContinue
mkdir -Force $ProtoFlat, $ProtoOut | Out-Null
$ProtoSource = "./one.interfaces.protocolbuffers/proto/one"
if (-not (Test-Path $ProtoSource)) { throw "$ProtoSource not found. Run: git submodule update --init" }
Get-ChildItem $ProtoSource -Recurse -Filter "*.proto" | Copy-Item -Destination $ProtoFlat
if (-not (Get-ChildItem $ProtoFlat -Filter "*.proto")) { throw "No .proto files found. Run: git submodule update --init" }
Push-Location $ProtoFlat
foreach ($proto in Get-ChildItem . -Filter "*.proto") {
    & "../$ProtocDir/bin/protoc.exe" --python_out=../protoc_out $proto.Name
    if ($LASTEXITCODE -ne 0) { throw "protoc failed for $($proto.Name)" }
}
Pop-Location

# Start from an empty package folder so stale files from earlier builds cannot reach the wheel
Remove-Item -Recurse -Force ./one_interfaces_python -ErrorAction SilentlyContinue
mkdir -Force ./one_interfaces_python

Copy-Item ./python/* ./one_interfaces_python
mkdir -Force ././one_interfaces_python/one_interfaces
Copy-Item "$ProtoOut/*.*" ./one_interfaces_python/one_interfaces
Move-Item -Force ./one_interfaces_python/__init__.py ./one_interfaces_python/one_interfaces

Copy-Item -Force ./one_interfaces_python/converter.py ./one_interfaces_python/one_interfaces
Set-Location ./one_interfaces_python/one_interfaces
py -3 converter.py
if ($LASTEXITCODE -ne 0) { throw 'Protobuf import conversion failed' }
Remove-Item converter.py
Set-Location ../


# Make a source package
$Command = "py -3 setup.py clean build"
Write-Output `n$Command
Invoke-Expression -Command $Command
if ($LASTEXITCODE -ne 0) { throw "$Command failed" }

$Command = "py -3 setup.py sdist"
Invoke-Expression -Command $Command
if ($LASTEXITCODE -ne 0) { throw "$Command failed" }
# Make a binary package
$Command = "py -3 setup.py clean build"
Write-Output `n$Command
Invoke-Expression -Command $Command
if ($LASTEXITCODE -ne 0) { throw "$Command failed" }
$Command = "py -3 setup.py bdist_wheel --python-tag py3"
Invoke-Expression -Command $Command
if ($LASTEXITCODE -ne 0) { throw "$Command failed" }
# In the one.interfaces.python/dist directory will be the source tarball and the binary wheel file

# Stop-Transcript
Set-Location ..\
