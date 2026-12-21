{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
  nodejs_22,
  makeWrapper,
}:

let
  version = "4.7.0";

  src = fetchFromGitHub {
    owner = "maathimself";
    repo = "mailflow";
    rev = "01d5bf62a9e75ddb09331b6e01f3e36b6f7d394e";
    hash = "sha256-JJBgwOYh8MVJgTJVT0tCncsT/hCjz6PSz/h22lXKuAk=";
  };

  frontend = buildNpmPackage {
    pname = "mailflow-frontend";
    inherit version src;
    sourceRoot = "${src.name}/frontend";
    nodejs = nodejs_22;
    npmDepsHash = "sha256-LCCyHGVsyTAO4kQU38rbx9ukiBRfABnOtxpMZNYOhBo=";

    # electron is only used for desktop packaging, never by the vite build.
    env.ELECTRON_SKIP_BINARY_DOWNLOAD = "1";

    installPhase = ''
      runHook preInstall
      cp -r dist $out
      runHook postInstall
    '';
  };

  backend = buildNpmPackage {
    pname = "mailflow-backend";
    inherit version src;
    sourceRoot = "${src.name}/backend";
    nodejs = nodejs_22;
    npmDepsHash = "sha256-WalVu0lF/t6aO58sEcvIwzpSJVCjdqpeQZTniJ+nQLU=";

    dontNpmBuild = true;
    npmFlags = [ "--omit=dev" ];

    nativeBuildInputs = [ makeWrapper ];

    installPhase = ''
      runHook preInstall
      mkdir -p $out/lib/mailflow $out/bin
      cp -r package.json node_modules src migrations $out/lib/mailflow/
      printf '{"version":"%s"}\n' "${version}" > $out/lib/mailflow/build-meta.json
      makeWrapper ${lib.getExe nodejs_22} $out/bin/mailflow-backend \
        --add-flags $out/lib/mailflow/src/index.js
      runHook postInstall
    '';

    meta.mainProgram = "mailflow-backend";
  };
in
{
  inherit frontend backend;
}
