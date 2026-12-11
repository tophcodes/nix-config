{python3Packages, ...}:
python3Packages.buildPythonApplication {
  pname = "aw-watcher-terminal";
  version = "0.1.0";
  pyproject = true;
  src = ./.;

  build-system = with python3Packages; [setuptools];

  dependencies = with python3Packages; [psutil requests];

  nativeCheckInputs = with python3Packages; [pytestCheckHook];
  pythonImportsCheck = ["aw_watcher_terminal"];

  meta.mainProgram = "aw-watcher-terminal";
}
