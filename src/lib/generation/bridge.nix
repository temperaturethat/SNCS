{ inputs, ... }:

{

  sncsInternal.helpers = {

    homeManagerIntegration = {
      _file = "SNCS Home Manager integration";
      home-manager.useGlobalPkgs = true;
      home-manager.useUserPackages = true;
      imports = [ inputs.home-manager.nixosModules.home-manager ];
    };

    mkBridgeModule =
      bridge: modules:

      { config, ... }:

      let

        account = config.users.users.${bridge.user};
        home = config.home-manager.users.${bridge.user}.home;

      in

      {
        home-manager.users.${bridge.user}.imports = modules;
        assertions = [
          {
            assertion = home.username == account.name && home.homeDirectory == account.home;
            message = "SNCS: bridge ${bridge.name} must match the username and home directory of user ${bridge.user}";
          }
        ];
      };
  };

}
