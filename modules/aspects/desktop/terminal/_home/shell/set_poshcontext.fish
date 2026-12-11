function set_poshcontext
    set -e POSH_REPO POSH_REPO_PATH POSH_JJ_BOOKMARK POSH_JJ_AHEAD POSH_JJ_REMOTE POSH_JJ_CHANGES POSH_JJ_PARENT

    # jj-where prints key=value lines: repo and path become POSH_REPO and
    # POSH_REPO_PATH, every other key POSH_JJ_<KEY>.
    for line in (jj-where 2>/dev/null)
        set -l kv (string split -m1 = -- $line)
        switch $kv[1]
            case repo
                set -gx POSH_REPO $kv[2]
            case path
                set -gx POSH_REPO_PATH $kv[2]
            case '*'
                set -gx POSH_JJ_(string upper -- $kv[1]) $kv[2]
        end
    end
end
