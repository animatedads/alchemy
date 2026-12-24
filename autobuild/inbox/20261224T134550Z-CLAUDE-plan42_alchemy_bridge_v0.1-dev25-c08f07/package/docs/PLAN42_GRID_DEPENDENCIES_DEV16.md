# Dev16 Grid qualification dependencies

AlchemyTest isolated runs of dev13 and dev14 passed the native checks but
could not load AlchemyClusteredApp.cls. Grid dev17's launcher configures
its own REXX_PATH and native library paths. The isolated estate must
therefore contain its pinned transitive packages, including
alchemy_rto_core_v0.1-dev6.

tests/estate_emulator/dependencies.json lists the exact Grid launcher
inputs. The preflight checks their presence before running the unchanged
Grid scenario. Include every listed package in both the AlchemyTest
requirements and estate preparation at the selected estate commit.
The lock is an availability check, not a substitute for the scenario.
