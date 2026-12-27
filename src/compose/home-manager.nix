{ config, inputs, ... }:

let

  inherit (config.sncsInternal) types;
  inherit (config.sncsInternal.helpers)
    assembleHostModules
    recordType
    resolveHost
    ;
  inherit (inputs.home-manager.lib) homeManagerConfiguration;

  publish =
    catalog: output: request:
    let
      host = resolveHost catalog "homeManager" output request.host;
      modules = assembleHostModules catalog host;
    in
    builtins.seq modules (homeManagerConfiguration {
      inherit modules;
      pkgs =
        inputs.nixpkgs.legacyPackages.${request.system}
          or (throw "SNCS: unsupported system ${request.system} for ${output}");
    });

in

{

  flake.flakeModules.default =
    { config, lib, ... }:
    let
      inherit (config.sncs) catalog;
    in
    {

      options.sncs.homeConfigurations = lib.mkOption {
        type = lib.types.attrsOf (recordType {
          options.host = lib.mkOption {
            type = types.name;
            description = "Registered Home Manager host to publish.";
          };
          options.system = lib.mkOption {
            type = lib.types.nonEmptyStr;
            description = "Target platform for the standalone home.";
          };
        });
        default = { };
        description = "Standalone homes keyed by flake output name.";
      };

      # Leave the default to Home Manager if the consumer imports its flake module.
      options.flake.homeConfigurations = lib.mkOption {
        type = lib.types.lazyAttrsOf lib.types.raw;
      };

      config.flake.homeConfigurations = builtins.seq catalog (
        lib.mapAttrs (publish catalog) config.sncs.homeConfigurations
      );
    };

}
