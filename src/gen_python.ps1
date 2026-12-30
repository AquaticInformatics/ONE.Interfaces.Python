
# protoc 29.6 generates code for the protobuf 5.29.6 runtime (fixes CVE-2026-0994).
# Keep this version in sync with the protobuf requirement in python/setup.py.
$ProtocVersion = "29.6"
$ProtocDir = "./protoc-$ProtocVersion"
if (-not (Test-Path "$ProtocDir/bin/protoc.exe")) {
    Invoke-WebRequest "https://github.com/protocolbuffers/protobuf/releases/download/v$ProtocVersion/protoc-$ProtocVersion-win64.zip" -OutFile "$ProtocDir.zip"
    Expand-Archive "$ProtocDir.zip" -DestinationPath $ProtocDir -Force
    Remove-Item "$ProtocDir.zip"
}

$ProtoFlat = "./protoc_flat"
$ProtoOut = "./protoc_out"
Remove-Item -Recurse -Force $ProtoFlat, $ProtoOut -ErrorAction SilentlyContinue
mkdir -Force $ProtoFlat, $ProtoOut | Out-Null
Get-ChildItem ./one.interfaces.protocolbuffers/proto/one -Recurse -Filter "*.proto" | Copy-Item -Destination $ProtoFlat
Push-Location $ProtoFlat
foreach ($proto in Get-ChildItem . -Filter "*.proto") {
    & "../$ProtocDir/bin/protoc.exe" --python_out=../protoc_out $proto.Name
    if ($LASTEXITCODE -ne 0) { throw "protoc failed for $($proto.Name)" }
}
Pop-Location

mkdir -Force ./one_interfaces_python

Copy-Item ./python/* ./one_interfaces_python
mkdir -Force ././one_interfaces_python/one_interfaces
Copy-Item "$ProtoOut/*.*" ./one_interfaces_python/one_interfaces
Move-Item -Force ./one_interfaces_python/__init__.py ./one_interfaces_python/one_interfaces

Copy-Item -Force ./one_interfaces_python/converter.py ./one_interfaces_python/one_interfaces
Set-Location ./one_interfaces_python/one_interfaces
python converter.py
if ($LASTEXITCODE -ne 0) { throw 'Protobuf import conversion failed' }
Remove-Item converter.py
Set-Location ../


# Make a source package
$Command = "python setup.py clean build"
Write-Output `n$Command
Invoke-Expression -Command $Command

$Command = "python setup.py sdist"
Invoke-Expression -Command $Command
# Make a binary package
$Command = "python setup.py clean build"
Write-Output `n$Command
Invoke-Expression -Command $Command
$Command = "python setup.py bdist_wheel"
Invoke-Expression -Command $Command
# In the one.interfaces.python/dist directory will be the source tarball and the binary wheel file

# Stop-Transcript
Set-Location ..\
