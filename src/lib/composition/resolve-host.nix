{ ... }:

{

  sncsInternal.helpers.resolveHost =
    catalog: class: output: name:
    let
      host = catalog.host.${name}.declaration or (throw "SNCS: unknown host ${name} for ${output}");
    in
    if host.class != class then throw "SNCS: expected ${class} host ${name} for ${output}" else host;

}
