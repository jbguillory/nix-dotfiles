{
  pkgs,
  lib,
  inputs,
  ...
}:
let
  vscode-marketplace =
    inputs.nix-vscode-extensions.extensions.${pkgs.stdenv.hostPlatform.system}.vscode-marketplace;
in
{
  home.packages = [ pkgs.nil ];
  programs.vscode = {
    enable = true;
    profiles.default = {
      extensions = with vscode-marketplace; [
        asvetliakov.vscode-neovim
      ];
      userSettings = {
        "editor.lineNumbers" = "relative";
        "files.autoSave" = "afterDelay";
        "files.autoSaveDelay" = 1000;
        "editor.tabSize" = 2;
        "editor.minimap.enabled" = false;
        "editor.guides.bracketPairs" = true;
        "editor.fontFamily" = "'VictorMono NF', 'Droid Sans Mono', 'monospace', monospace";
        "editor.renderWhitespace" = "all";
        "docker.extension.enableComposeLanguageServer" = false;
        "vs-kubernetes" = {
          "vs-kubernetes.namespace" = "";
          "vs-kubernetes.kubectl-path" = "";
          "vs-kubernetes.helm-path" = "";
          "vs-kubernetes.minikube-path" = "";
          "vs-kubernetes.kubectlVersioning" = "user-provided";
          "vs-kubernetes.outputFormat" = "yaml";
          "vs-kubernetes.kubeconfig" = "";
          "vs-kubernetes.knownKubeconfigs" = [ ];
          "vs-kubernetes.autoCleanupOnDebugTerminate" = false;
          "vs-kubernetes.nodejs-autodetect-remote-root" = true;
          "vs-kubernetes.nodejs-remote-root" = "";
          "vs-kubernetes.nodejs-debug-port" = 9229;
          "vs-kubernetes.dotnet-vsdbg-path" = "~/vsdbg/vsdbg";
          "vs-kubernetes.local-tunnel-debug-provider" = "";
          "checkForMinikubeUpgrade" = true;
          "imageBuildTool" = "Docker";
        };
        "[dockercompose]" = {
          "editor.insertSpaces" = true;
          "editor.tabSize" = 2;
          "editor.autoIndent" = "advanced";
          "editor.quickSuggestions" = {
            "other" = true;
            "comments" = false;
            "strings" = true;
          };
          "editor.defaultFormatter" = "redhat.vscode-yaml";
        };
        "[github-actions-workflow]" = {
          "editor.defaultFormatter" = "redhat.vscode-yaml";
        };
        "terminal.integrated.scrollback" = 10000;
        "claudeCode.disableLoginPrompt" = true;
        "claudeCode.preferredLocation" = "panel";
      };
    };
  };
}
