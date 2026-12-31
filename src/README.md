One_Interfaces
==============
Python bindings for One protobuf packages.

Supported File Formats
======================
Wheel file and source tar ball

Requirements
============
Python 3.8 or later and the protobuf runtime 5.29.6 or later (below 6). The
package installs a matching protobuf version automatically.

Usage
=====

pip install one_interfaces-<version>-py3-none-any.whl
or once package has been published to pypi
pip install one_interfaces==<version>

Building
========
Run on Windows with Python (setuptools and wheel installed):

git submodule update --init
cd src
.\gen_python.ps1

The script downloads protoc 29.6, generates the Python code from the .proto
files in the ONE.Interfaces.ProtocolBuffers submodule, and builds the source
tar ball and the wheel in one_interfaces_python/dist.

The protoc version must match the protobuf runtime version. When the minimum
protobuf version in python/setup.py changes, update $ProtocVersion in
gen_python.ps1 as well.

Testing
=======

