{ config, lib, ... }:

let

  inherit (config.sncsInternal) types;

in

{

  sncsInternal.types.bridge = config.sncsInternal.helpers.recordType {
    options = {

      name = lib.mkOption { type = types.name; };

      host = lib.mkOption { type = types.name; };

      # A NixOS account key can start with an underscore.
      user = lib.mkOption { type = lib.types.nonEmptyStr; };

      forward = lib.mkOption {
        type = lib.types.listOf types.name;
        default = [ ];
      };
    };
  };

}
