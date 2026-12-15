# AeroSpace workspaces in the order SketchyBar shows them. `key` drives the
# alt-<key> / alt-shift-<key> bindings in aerospace.nix.
map
  (n: {
    name = toString n;
    key = toString n;
  })
  [
    1
    2
    3
    4
    5
    6
    7
    8
    9
  ]
++ [
  {
    name = "Terminal";
    key = "t";
  }
  {
    name = "Communication";
    key = "c";
  }
  {
    name = "Browser";
    key = "b";
  }
  {
    name = "Development";
    key = "d";
  }
  {
    name = "Notes";
    key = "n";
  }
  {
    name = "Files";
    key = "f";
  }
  {
    name = "Agents";
    key = "a";
  }
  {
    name = "Sessions";
    key = "s";
  }
]
