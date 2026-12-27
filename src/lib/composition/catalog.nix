{ lib, ... }:

let

  indexByName =
    category: records:
    let
      add =
        entries: record:
        let
          inherit (record) name file;
        in
        if builtins.hasAttr name entries then
          throw "SNCS: duplicate ${category} ${name} in ${entries.${name}.file} and ${file}"
        else
          entries // { ${name} = record; };
    in
    lib.foldl' add { } records;

in

{

  sncsInternal.helpers.buildCatalog =
    registrations:
    let
      catalog = {
        host = indexByName "host" registrations.hosts;
        feature = indexByName "feature" registrations.features;
        interface = indexByName "interface" registrations.interfaces;
        nativeModule = indexByName "native module" registrations.nativeModules;
      };
    in
    # Check every index even without publications. Leave record values lazy.
    lib.foldl' (result: index: builtins.seq index result) catalog (builtins.attrValues catalog);

}
