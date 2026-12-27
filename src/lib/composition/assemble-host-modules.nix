{ config, lib, ... }:

let

  inherit (config.sncsInternal.helpers)
    mkTargetFeatureModule
    mkLocalInterfaceModule
    resolveHostFeatures
    validateFeaturePermissions
    ;
  inherit (config.sncsInternal.var) blockedNativeRoots;

  resolveNativeNames =
    catalog: host: features:
    let
      addFeature =
        names: feature:
        let
          add =
            seen: name:
            let
              record =
                catalog.nativeModule.${name}
                  or (throw "SNCS: ${feature.name} requests unknown native module ${name} on ${host.class} host ${host.name}");
            in
            if builtins.elem name seen then
              seen
            else if builtins.hasAttr (host.class + "Module") record.declaration then
              seen ++ [ name ]
            else
              throw "SNCS: ${feature.name} requests native module ${name} on host ${host.name}, but the module does not support ${host.class} (registered in ${record.file})";
        in
        lib.foldl' add names feature.declaration.nativeImports;
    in
    lib.foldl' addFeature [ ] features;

  assembleNative =
    catalog: class: name:
    let
      record = catalog.nativeModule.${name};
    in
    {
      inherit (record) file;
      module =
        builtins.addErrorContext "while selecting ${class} native module ${name} from ${record.file}:"
          record.declaration.${class + "Module"};
    };

  requiredNames =
    catalog: host: feature:
    let
      check =
        name:
        if builtins.hasAttr name catalog.interface then
          name
        else
          throw "SNCS: ${feature.declaration.name} requires unknown interface ${name} on ${host.class} host ${host.name}";
    in
    map check feature.declaration.requires;

  assembleInterface =
    catalog: name:
    let
      record = catalog.interface.${name};
    in
    {
      inherit (record) file;
      module = mkLocalInterfaceModule record.declaration;
    };

  assembleFeature =
    class: context: feature:
    let
      declaration = validateFeaturePermissions blockedNativeRoots.${class} feature.declaration;
    in
    {
      inherit (feature) file;
      module = builtins.seq declaration (mkTargetFeatureModule declaration class context);
    };

  withLocation = entry: lib.setDefaultModuleLocation entry.file entry.module;

in

{

  sncsInternal.helpers.assembleHostModules =
    catalog: host:
    let
      features = resolveHostFeatures catalog host;
      nativeNames = resolveNativeNames catalog host features;
      nativeModules = map (assembleNative catalog host.class) nativeNames;
      activeLocalNames = lib.unique (lib.concatMap (requiredNames catalog host) features);
      interfaces = map (assembleInterface catalog) activeLocalNames;
      featureModules = map (assembleFeature host.class { inherit activeLocalNames; }) features;
      entries = nativeModules ++ interfaces ++ featureModules;
      # Check selected modules before wrapping them in lazy imports. Only force
      # the outer value: an attribute-set module may contain lazy option values.
      checked = map (entry: builtins.seq entry.module true) entries;
    in
    builtins.deepSeq activeLocalNames (builtins.deepSeq checked (map withLocation entries));

}
