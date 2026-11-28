{ pkgs }:
pkgs.stdenvNoCC.mkDerivation {
  pname = "codex";
  version = "0.169.1";
  src = pkgs.fetchurl {
    url = "https://registry.npmjs.org/@openai/codex/-/codex-0.169.1-linux-x64.tgz";
    hash = "sha512-KmlHQ/lB9jcn8Yy5z/tWCpSPsqBvI3pU+0PUPccr+pKiiU2NJSCvZcAD7s3dmIFq5ZvGYtGcSn2KdFFdaPQICg==";
  };
  dontBuild = true;
  dontFixup = true;
  installPhase = ''
    mkdir -p "$out/libexec" "$out/bin"
    cp -r vendor/x86_64-unknown-linux-musl "$out/libexec/codex"
    ln -s "$out/libexec/codex/bin/codex" "$out/bin/codex"
  '';
}
