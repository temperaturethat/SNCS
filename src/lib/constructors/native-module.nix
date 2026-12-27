{ config, ... }:

let

  inherit (config.sncsInternal.types) nativeModule;
  inherit (config.sncsInternal.helpers) validateDeclaration validateNativeModule;

in

{

  flake.lib.mkNativeModule =
    raw:
    let
      declaration = validateDeclaration nativeModule validateNativeModule raw;
    in
    builtins.seq declaration {

      sncs.localRegistrations.nativeModules = [
        {
          inherit (declaration) name;
          inherit declaration;
        }
      ];
    };

}
