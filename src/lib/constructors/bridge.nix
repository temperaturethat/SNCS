{ config, ... }:

let

  inherit (config.sncsInternal.types) bridge;
  inherit (config.sncsInternal.helpers) validateDeclaration validateBridge;

in

{

  flake.lib.mkBridge =
    raw:
    let
      declaration = validateDeclaration bridge validateBridge raw;
    in
    builtins.seq declaration {

      sncs.localRegistrations.bridges = [
        {
          inherit (declaration) name;
          inherit declaration;
        }
      ];
    };

}
