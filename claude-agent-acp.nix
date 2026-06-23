{ pkgs }:

pkgs.buildNpmPackage rec {
  pname = "claude-agent-acp";
  version = "0.49.0";

  src = pkgs.fetchFromGitHub {
    owner = "agentclientprotocol";
    repo = "claude-agent-acp";
    rev = "v${version}";
    hash = "sha256-1j6AsPS++TCnME3+gFjRLoeiYg9Pc4c8JFBBtYLhXho=";
  };

  npmDepsHash = "sha256-opllBpp1zoRMpBujIbsOiRHfPRHoJ2fh8x7xTkDzKn4=";
  npmBuildScript = "build";
}
