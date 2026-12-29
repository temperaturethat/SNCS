#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

passed=()

evaluate() {
  nix eval --impure --json --file tests/default.nix "$1"
}

check() {
  local result
  if ! result=$(evaluate "$1") || [[ $result != true ]]; then
    printf 'FAIL %s: %s\n' "$1" "$result" >&2
    exit 1
  fi
  passed+=("$1")
  printf 'PASS %s\n' "$1"
}

reject() {
  local result
  if result=$(evaluate "$1" 2>&1) || [[ $result != *"error:"* || $result != *"$2"* ]]; then
    printf 'FAIL %s: expected %s, got %s\n' "$1" "$2" "$result" >&2
    exit 1
  fi
  local label
  for label in "${@:3}"; do
    if [[ $result != *"$label"* ]]; then
      printf 'FAIL %s: missing %s in diagnostic: %s\n' "$1" "$label" "$result" >&2
      exit 1
    fi
  done
  passed+=("$1")
  printf 'PASS %s\n' "$1"
}

# authoring.nix
check nixosLeaf
check homeLeaf
check registrationsLeaf
check consumerOptions
check noImplicitModules
check explicitModules
check hostLeaf
check featureLeaf
check interfaceLeaf
check bridgeLeaf
check nativeModuleLeaf
check privateHelpers
check mergedLibrary
check lazyLibrary
check libraryEnumeration
reject featureCollision 'defined multiple times' flake.lib.mkFeature
reject hostCollision 'defined multiple times' flake.lib.mkHost
check library
reject invalidHost 'not of type' declaration.features
reject invalidClass 'not of type' declaration.class
reject emptyName 'not of type' declaration.name
reject unrecognizedField 'does not exist' declaration.nativeWrite
reject invalidDeclaration 'not of type' declaration.nativeWrites
reject invalidCallback 'not of type' declaration.nixosModule
reject invalidFeatureName 'not of type' declaration.name
reject invalidSpecial 'not of type' declaration.specialRequires
reject noReadPermission 'SNCS: unmatched cannot read networking'
reject blockedSpecialisation 'SNCS: unused cannot request specialisation'
reject blockedUnused 'SNCS: forbidden cannot request _module'
reject restrictedHostClass 'not of type' declaration.class homeManager
reject targetSpecificRoot 'SNCS: test cannot request exampleRoot'
check hostDependencies
check assembledFeatures
check featureOrder

# registrations.nix
check registrationSchemas
reject invalidLocalExport 'SNCS: test cannot request sncs' export.nix
check emptyRegistrations
reject hostInFeatureList 'does not exist' sncs.localRegistrations.features declaration.class malformed.nix
reject featureInHostList 'has no value defined' sncs.localRegistrations.hosts declaration.class
reject duplicateFeatures 'SNCS: duplicate feature test' first.nix second.nix
check separateRegistrations
reject customFeatureFactory 'does not exist' mkModule direct.nix
reject directBlocked 'SNCS: test cannot request image'
reject directUndeclaredWrite 'SNCS: test cannot write networking'
check directFeature
check nameNamespaces
reject duplicateOneDefinition 'SNCS: duplicate host machine' malformed.nix
check normalizedDefaults
check recordLocations
reject functionRegistration 'not of type' sncs.localRegistrations malformed.nix
reject functionDeclaration 'not of type' declaration malformed.nix
reject moduleSyntaxRegistration 'not of type' sncs.localRegistrations malformed.nix
reject moduleSyntaxDeclaration 'not of type' declaration malformed.nix
check lazyDirectCallback
check emptyHostFeatures
reject unselectedBlockedRead 'SNCS: test cannot request _module'
reject unselectedPermissionFailure 'SNCS: test cannot read networking without nativeWrites'
reject injectedSource 'read-only' file malformed.nix
reject nameMismatch 'SNCS: registration name alias does not match declaration name test' malformed.nix
reject missingDeclarationName 'has no value defined' declaration.name
reject wrongDeclarationCallback 'not of type' commonModule malformed.nix
reject wrongDeclarationList 'not of type' nativeWrites malformed.nix
reject unknownDeclarationField 'does not exist' declaration.typo malformed.nix
reject nonFunctionFactory 'does not exist' mkModule malformed.nix
reject unknownRegistrationField 'does not exist' extra malformed.nix
reject emptyRegistrationName 'not of type' name malformed.nix
reject missingRegistrationName 'has no value defined' sncs.localRegistrations.hosts .name
reject legacyKind 'does not exist' kind malformed.nix
reject invalidRegisteredClass 'not of type' declaration.class malformed.nix
reject hostFactory 'does not exist' mkModule malformed.nix

# providers.nix
check combinedRegistrations
check sharedCatalog
reject overrideRegistrations 'read-only' sncs.registrations
reject overrideCatalog 'read-only' sncs.catalog
check providerLocalOnly
check explicitProviders
reject missingProvider 'SNCS: unknown feature host-laptop for host work'
reject duplicateProviders 'SNCS: duplicate feature host-laptop' source-host-laptop.nix other.nix
reject duplicateLocalHost 'SNCS: duplicate host work' local.nix B.nix
reject providerBlocked 'SNCS: remote cannot request _module' remote.nix
reject providerNameMismatch 'SNCS: registration name wrong does not match declaration name remote' remote.nix
reject providerFactory 'does not exist' sncs.providers mkModule
reject providerMissingFile 'has no value defined' sncs.providers .file
check emptyProvider
check partialProviders
reject providerUnknownField 'does not exist' sncs.providers featurs
reject providerMalformedDeclaration 'not of type' sncs.providers declaration.nixosModule
reject providerHostMismatch 'SNCS: registration name wrong does not match declaration name work' B.nix
check providerLazyCallback
reject providerUndeclaredWrite 'SNCS: domain cannot write networking'
check providerPublication
check providerExport

# feature-modules.nix
reject noWrite 'SNCS: bad cannot write networking'
check common
check wrapped
check disabledWrite
check orderedValue
reject hiddenWrite 'SNCS: hidden cannot write networking'
reject unsupportedWrapper 'SNCS: unsupported fragment wrapper in invalid-wrapper'
reject unsupportedAfter 'SNCS: unsupported fragment wrapper in invalid-wrapper'
reject unsupportedDefinition 'SNCS: unsupported fragment wrapper in invalid-wrapper'
reject invalidFragment 'SNCS: invalid must return an attribute set'
check nativeRead
check nativeUnderscore
reject ignoredCollision 'SNCS: conflicting key lib'
check packageKey
reject missingPackages "attribute 'pkgs' missing"
check missingRootFallback
check lazyNativeValue
reject demandedNativeValue 'unused option was forced'

# records.nix
check hostFieldDefault
reject wrappedHost 'SNCS constructor' 'plain attribute set'
reject wrappedFeature 'SNCS constructor' 'plain attribute set'
reject wrappedInterface 'SNCS constructor' 'plain attribute set'
reject wrappedNative 'SNCS constructor' 'plain attribute set'
reject wrappedBridge 'SNCS constructor' 'plain attribute set'
reject nestedHost 'SNCS constructor' 'plain attribute set'
reject nestedProvider 'SNCS attribute record' 'sncs.providers' declaration
reject nestedLocal 'SNCS attribute record' 'sncs.localRegistrations' declaration
reject nestedNixosRequest 'SNCS attribute record' 'sncs.nixosConfigurations.demo'
reject nestedHomeRequest 'SNCS attribute record' 'sncs.homeConfigurations.demo'
check splitHomeRequest

# names.nix
reject contextualUser 'not of type' declaration.user context-free
reject contextualRead 'not of type' declaration.nativeRequires context-free
reject contextualWrite 'not of type' declaration.nativeWrites context-free
reject contextualSpecial 'not of type' declaration.specialRequires context-free
reject contextualSystem 'not of type' sncs.homeConfigurations.demo.system context-free
reject contextualFeature 'not of type' declaration.name context-free
reject contextualReference 'not of type' sncs.nixosConfigurations._demo.host context-free
reject contextualProvider 'not of type' sncs.providers .features .name context-free
check literalName
reject reservedHost 'not of type' declaration.name underscore
reject reservedFeature 'not of type' declaration.name underscore
reject reservedInterface 'not of type' declaration.name underscore
reject reservedInput 'not of type' declaration.inputs underscore
reject reservedOutput 'not of type' declaration.outputs underscore
reject emptyInterfaceField 'not of type' declaration.inputs non-empty
reject typeMarkerInterface 'not of type' declaration.name underscore
reject typeMarkerInput 'not of type' declaration.inputs underscore
reject typeMarkerOutput 'not of type' declaration.outputs underscore
reject reservedSelection 'not of type' declaration.features underscore
reject reservedRequirement 'not of type' declaration.requires underscore
reject reservedExtension 'not of type' declaration.extends underscore
reject reservedHostReference 'not of type' sncs.nixosConfigurations._demo.host underscore
reject reservedLocalRecord 'not of type' sncs.localRegistrations.features .name underscore
reject reservedProviderRecord 'not of type' sncs.providers .features .name underscore
check underscoreOutput
check internalUnderscores

# interfaces.nix
check interfacePublication
check interfaceSource
reject duplicateInterface 'SNCS: duplicate interface personal-information' duplicate.nix source-personal-information.nix
reject badImportedInterface 'not of type' declaration.outputs.message.value sncs.providers
check submoduleInterface
reject badInterfaceType 'not of type' declaration.inputs.field.type
reject missingOutputFunction 'has no value defined' declaration.outputs.message.value
reject overlappingInterfaces 'SNCS: both cannot require and extend shared'
check unselectedRequirement
reject emptyRequirement 'not of type' declaration.requires
reject badExtendModule 'not of type' declaration.extendModule
reject badExtension 'not of type' declaration.extends
reject providerOverlap 'SNCS: both cannot require and extend shared' both.nix
reject interfaceSpecialCollision 'SNCS: conflicting key lib in test-feature'
reject interfaceNativeCollision 'SNCS: conflicting key networking in test-feature'
reject firstInterfaceRequester 'SNCS: zulu requires unknown interface unavailable on nixos host machine'
reject firstMissingInterface 'SNCS: test-feature requires unknown interface zulu on nixos host machine'
reject unknownInterface 'SNCS: test-feature requires unknown interface missing-interface' nixos machine
reject undeclaredContribution 'SNCS: test-feature cannot extend personal-information'

# interface-modules.nix
reject missingInput 'has no value defined' sncs.inputs.text.line
check mixedContributions
reject unknownInput 'does not exist' sncs.inputs.text.typo
reject privateWrite 'SNCS: intruder cannot write sncs'
check emptyInputs
check mergedInputs
check underscorePayload
reject wrongInput 'not of type' sncs.inputs.text.line
reject wrongOutput 'not of type' sncs.outputs.text.message
reject readOnlyOutput 'read-only' sncs.outputs.text.message
check inactiveContributions
check interfaceProjection
check interfaceCycle
check wrappedContribution
reject hiddenContribution 'SNCS: hidden cannot extend unauthorized'
reject orderedContribution 'SNCS: unsupported fragment wrapper in order'
reject invalidContribution 'SNCS: invalid must return an attribute set'

# native-modules.nix
reject nativeProviderNoTargets 'SNCS: native module empty' 'at least one target' source.nix
reject nativeProviderUnknown 'does not exist' sncs.providers declaration.typo
reject nativeRawProviderInvalid 'not of type' sncs.providers declaration.nixosModule source.nix 42
reject nativeProviderInvalid 'not of type' 'native module invalid' export.nix 42
check nativeInvalidUnused
check nativeHomeSelection
check nativeDistinctNames
check nativeOrder
reject nativeMissing 'SNCS: first requests unknown native module missing' 'nixos host box'
reject nativeOtherClass 'SNCS: client requests native module other' 'does not support nixos' 'host box' assembly.nix
reject nativeUnsupportedHome 'SNCS: client requests native module system-only' 'does not support homeManager' 'host box' assembly.nix
check nativeLazySelection
reject nativeThrowingSelection 'forced the unused Home Manager variant'
reject nativeInvalidSelection 'not of type' declaration.nixosModule 42
check nativeRequests
reject nativeRequestEmpty 'not of type' declaration.nativeImports non-empty
reject nativeRequestReserved 'not of type' declaration.nativeImports underscore
reject nativeRequestFunction 'not of type' declaration.nativeImports
reject nativeRequestModule 'not of type' declaration.nativeImports
reject nativeRequestPath 'not of type' declaration.nativeImports
reject nativeDisjointDuplicate 'SNCS: duplicate native module driver' local.nix export.nix
reject nativeDuplicate 'SNCS: duplicate native module driver' duplicate.nix export.nix
reject nativeDuplicateNixos 'SNCS: duplicate native module driver' source.nix other.nix
check nativeBothTargets
check nativeExport
check nativeRoundTrip
reject nativeEmptyLocal 'SNCS: native module empty' 'at least one target' local.nix
reject nativeProviderMismatch 'SNCS: registration name other' driver source.nix
reject nativeMissingName 'has no value defined' declaration.name
check nativeConstructor
reject nativeMissingTarget 'SNCS: native module missing' 'at least one target'
reject nativeInvalidName 'not of type' declaration.name
reject nativeUnknownField 'does not exist' declaration.typo

# native-publication.nix
check nativeConfigForce
check nativeConfigDefault
check nativeConfigDisabled
check nativeConfigMerge
check nativeProfile
check nativePath
check nativePublication
check nativeProvenance
check nativeNoImplicitRead
reject nativeNoImplicitWrite 'SNCS: client cannot write driver'

# publication.nix
check registrationOnly
reject nixosRejectPkgs 'does not exist' sncs.nixosConfigurations.demo.pkgs
reject nixosRejectModule 'not of type' sncs.nixosConfigurations.demo 'SNCS attribute record' _module
reject missingHost 'SNCS: unknown host example'
reject wrongClass 'SNCS: expected nixos host example'
reject duplicateHosts 'SNCS: duplicate host example' alpha beta
reject missingFeature 'SNCS: unknown feature host-laptop for host example'
check lazyCallback
check unselectedBlockedFeature
check featureLocation
check laptop
reject blocked 'SNCS: blocked cannot request home-manager'
reject unknownNativeOption 'does not exist' missingSNCSOption
check specialArguments
check duplicateRequest
check derivation

# home-publication.nix
check homeSharedKey
check homeOverlay
check homeDerivation
reject homeMissingFeature 'SNCS: unknown feature missing for host standalone'
reject homeMissingNative 'SNCS: reader requests unknown native module absent on homeManager host standalone'
reject homeWrongTarget 'SNCS: reader requests native module other' 'does not support homeManager' homes.nix
reject homeHostSystem 'does not exist' declaration.system
reject homeSubmodule 'SNCS: reserved cannot request submoduleSupport'
reject homeUninstall 'SNCS: reserved cannot request uninstall'
reject homeFiles 'SNCS: reserved cannot request home-files'
check homeUnselected
reject homeForbiddenWrite 'SNCS: unlisted cannot write home'
check emptyHomes
check homeSchema
check mixedHomes
reject homeConflict 'defined multiple times' flake.homeConfigurations.demo
reject homeOfficialConflict 'defined multiple times' flake.homeConfigurations.demo
reject duplicateHomeCatalog 'SNCS: duplicate host standalone'
reject homeUnknown 'SNCS: unknown host absent for demo'
reject homeClass 'SNCS: expected homeManager host standalone for demo'
reject homeMissingHost 'has no value defined' sncs.homeConfigurations.demo.host
reject homeMissingSystem 'has no value defined' sncs.homeConfigurations.demo.system
check homeMatchingPlatform
reject homeResetAssertions 'SNCS: platform mismatch in home demo' 'expected x86_64-linux' 'got aarch64-linux'
reject homeChangedPlatform 'SNCS: platform mismatch in home demo' 'expected x86_64-linux' 'got aarch64-linux'
reject homeForcedPlatform 'SNCS: platform mismatch in home demo' 'expected x86_64-linux' 'got aarch64-linux'
reject homeInvalidSystem 'SNCS: unsupported system not-a-platform for demo'
reject homeEmptySystem 'not of type' sncs.homeConfigurations.demo.system
reject homeRejectPkgs 'does not exist' sncs.homeConfigurations.demo.pkgs
reject homeRejectModule 'not of type' sncs.homeConfigurations.demo 'SNCS attribute record' _module
reject homeRejectArgs 'does not exist' sncs.homeConfigurations.demo.extraSpecialArgs
reject homeReservedHost 'not of type' sncs.homeConfigurations.demo.host underscore
check homeLazy
check standaloneHome

# bridges.nix
check bridgeRegistration
reject bridgeMissingName 'has no value defined' declaration.name
reject bridgeInvalidList 'not of type' declaration.forward
check bridgeUnderscoreUser
reject bridgeContextualProvider 'not of type' sncs.providers .user context-free
reject bridgeRawUser 'not of type' declaration.user sncs.providers
reject bridgeRawRecord 'does not exist' isBridge sncs.providers
reject bridgeRawName 'not of type' declaration.host underscore

reject bridgeMissingUser 'has no value defined' declaration.user
reject bridgeMissingHost 'has no value defined' declaration.host
reject bridgeUnknownField 'does not exist' declaration.requires
reject bridgeModule 'not of type' 'SNCS attribute record' _module
reject bridgeBadName 'not of type' declaration.name underscore
reject bridgeBadHost 'not of type' declaration.host non-empty
reject bridgeBadForward 'not of type' declaration.forward underscore
reject bridgeEmptyUser 'not of type' declaration.user non-empty
check bridgeRaw
reject bridgeRawMissing 'has no value defined' sncs.providers declaration.user
reject bridgeRawUnknown 'does not exist' sncs.providers declaration.option
reject bridgeRawModule 'not of type' sncs.providers _module
reject bridgeRawMismatch 'does not match declaration name other' raw.nix
reject bridgeRawForward 'not of type' sncs.providers declaration.forward
reject bridgeDuplicate 'duplicate bridge alice-home' raw.nix provider.nix
reject bridgeCollision 'SNCS: duplicate feature' alice-home feature.nix provider.nix

# embedded.nix
check bridgeEmpty
check bridgeAbsent
reject bridgeUnknownChild 'SNCS: unknown host tools' alice-home provider.nix
reject bridgeWrongHost 'SNCS: expected homeManager host tools' alice-home provider.nix
reject bridgeDoubleUser 'SNCS: bridges alice-home' again provider.nix parent.nix 'same user alice on host box'
reject bridgeNested 'SNCS:' 'cannot select bridge alice-home' tools
reject bridgeMissingFeature 'SNCS: unknown feature unknown for host tools'
reject bridgeChildBlocked 'SNCS: blocked cannot request uninstall'
check bridgeChildLazy
reject bridgeStandalone 'SNCS:' 'cannot select bridge alice-home' tools

check bridgeIntegration
check bridgePackages

check bridgeIdentity
check bridgeAssertionScope
check bridgeResetAssertions
reject bridgeDuplicateLogin 'SNCS: duplicate username alice' 'alice-home' 'alias-home'
check bridgeUid
check bridgeForcedUid
check bridgeClearedUid
check bridgeAssignedUid
check bridgeForcedUser
check bridgeForcedHome
reject bridgeIdentityConflict 'conflicting definition values' home-manager.users.alice.home.username
check bridgeNoAccount

check bridgeDerivation

# forwarding.nix
reject bridgeFirstMissing 'SNCS: ordered requires unknown interface zulu on nixos host box'
reject bridgeFirst 'SNCS: link requires unknown interface message' 'nixos host box'
reject featureFirst 'SNCS: ordinary requires unknown interface message' 'nixos host box'
check bridgeInactive
check bridgeRead
check bridgeIndependent
check forwardedMixed

reject forwardedWrite 'SNCS: writer cannot extend forwarded interface message' 'user alice'
reject forwardedUnreadWrite 'SNCS: writer cannot extend forwarded interface message' 'user alice'
reject forwardedWrappedWrite 'SNCS: writer cannot extend forwarded interface message' 'user alice'
check discardedLocal

check importedBridge
check forwardedStandalone
check forwardedFinal
reject forwardedOverride 'read-only' home-manager.users.alice.sncs.outputs.message.greeting
check forwardedUnused
reject forwardedNoFallback 'has no value defined' sncs.inputs.message.text

# bridge-syncthing.nix
check syncthingEmbedded
check syncthingSystem

# Enumerating names does not force the expected failures. Keep duplicates
# in the sorted runner output so skipped and repeated cases both fail.
declared=$(nix eval --impure --raw --file tests/default.nix \
  --apply 'tests: builtins.concatStringsSep "\n" (builtins.attrNames tests)')
if [[ -z $declared ]]; then
  printf 'FAIL: no tests declared\n' >&2
  exit 1
fi
actual=$(printf '%s\n' "${passed[@]}" | LC_ALL=C sort)
diff -u --label declared --label executed <(printf '%s\n' "$declared") <(printf '%s\n' "$actual")
printf 'Passed all %d tests.\n' "${#passed[@]}"
