{
  # `share <file>`: uploads to Zipline and copies the URL. Reads ZIPLINE_URL
  # and ZIPLINE_TOKEN from the environment.
  flake.modules.homeManager.share = {pkgs, ...}: {
    programs.fish.functions.share = ''
      if test (count $argv) -eq 0
          echo "usage: share <file>" >&2
          return 1
      end
      switch $argv[1]
          case -h --help
              echo "usage: share <file>"
              echo ""
              echo "Upload <file> to Zipline ($ZIPLINE_URL) and copy URL to clipboard."
              echo ""
              echo "Options:"
              echo "  -h, --help  show this help"
              echo ""
              echo "Env (sourced from zipline.env via fish init):"
              echo "  ZIPLINE_URL    Zipline base URL"
              echo "  ZIPLINE_TOKEN  API token"
              return 0
      end
      if test -z "$ZIPLINE_URL" -o -z "$ZIPLINE_TOKEN"
          echo "ZIPLINE_URL/ZIPLINE_TOKEN not set. Is zipline.env sourced?" >&2
          return 1
      end
      set path $argv[1]
      if not test -f $path
          echo "no such file: $path" >&2
          return 1
      end
      set mime (${pkgs.file}/bin/file --brief --mime-type $path)
      set body (curl -fsS \
          -H "authorization: $ZIPLINE_TOKEN" \
          -H "x-zipline-original-name: true" \
          -F "file=@$path;type=$mime" \
          "$ZIPLINE_URL/api/upload")
      or begin
          echo "upload failed" >&2
          return 1
      end
      set url (echo $body | jq -r '.files[0].url')
      if test -z "$url" -o "$url" = "null"
          echo "no url in response: $body" >&2
          return 1
      end
      echo $url | wl-copy
      echo $url
    '';
  };
}
