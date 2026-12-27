{ config, lib, ... }:

let

  inherit (config.sncsInternal.helpers)
    mkTargetFeatureModule
    mkLocalInterfaceModule
    resolveHostFeatures
    validateFeaturePermissions
    ;
  inherit (config.sncsInternal.var) blockedNativeRoots;

  # Resolve the first request in host order, before a later request can mask
  # its diagnostic. Compare only names, never module values or callbacks.
  resolveRequests =
    field: lookup: features:
    let
      addFeature =
        records: feature:
        let
          add =
            selected: name:
            if builtins.any (record: record.name == name) selected then
              selected
            else
              let
                record = lookup feature name;
              in
              builtins.seq record (selected ++ [ record ]);
        in
        lib.foldl' add records feature.declaration.${field};
    in
    lib.foldl' addFeature [ ] features;

  resolveNative =
    catalog: host: feature: name:
    let
      record =
        catalog.nativeModule.${name}
          or (throw "SNCS: ${feature.name} requests unknown native module ${name} on ${host.class} host ${host.name}");
    in
    if builtins.hasAttr (host.class + "Module") record.declaration then
      record
    else
      throw "SNCS: ${feature.name} requests native module ${name} on host ${host.name}, but the module does not support ${host.class} (registered in ${record.file})";

  resolveInterface =
    catalog: host: feature: name:
    catalog.interface.${name}
      or (throw "SNCS: ${feature.name} requires unknown interface ${name} on ${host.class} host ${host.name}");

  assembleNative = class: record: {
    inherit (record) file;
    module =
      builtins.addErrorContext
        "while selecting ${class} native module ${record.name} from ${record.file}:"
        record.declaration.${class + "Module"};
  };

  assembleInterface = record: {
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
      native = resolveRequests "nativeImports" (resolveNative catalog host) features;
      interfaces = resolveRequests "requires" (resolveInterface catalog host) features;
      context.activeLocalNames = map (record: record.name) interfaces;
      entries =
        map (assembleNative host.class) native
        ++ map assembleInterface interfaces
        ++ map (assembleFeature host.class context) features;
    in
    # Force each module before the location wrapper hides it in lazy imports.
    # Leave its option values and function body for the target evaluator.
    lib.foldl' (modules: entry: builtins.seq entry.module modules) (map withLocation entries) entries;

}
