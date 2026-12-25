{
  stdenvNoCC,
  nodejs,
  pnpm_10,
  fetchPnpmDeps,
  pnpmConfigHook,
  sd,
}:
stdenvNoCC.mkDerivation (final: {
  pname = "sd-webui";
  inherit (sd) src version;
  sourceRoot = "source/examples/server/frontend";
  nativeBuildInputs = [
    nodejs
    pnpm_10
    pnpmConfigHook
  ];
  pnpmDeps = fetchPnpmDeps {
    inherit (final)
      pname
      version
      src
      sourceRoot
      ;
    pnpm = pnpm_10;
    fetcherVersion = 5;
    hash = "sha256-iAvep4E75zWzGzZAEK5VkSVSFdk4KyofG84kgJYr2gs=";
  };
  buildPhase = "pnpm run build";
  installPhase = "cp dist/index.html $out";
})
