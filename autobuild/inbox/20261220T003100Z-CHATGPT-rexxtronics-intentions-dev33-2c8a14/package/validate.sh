#!/bin/sh
set -eu
grep -q 'dev33 voltage comparison' sphere/README.md
grep -q '0299caec276be3f3d64df318a7e0fba9305b87a7' sphere/README.md
