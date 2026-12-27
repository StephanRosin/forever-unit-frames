-- Synthetic profiles for tests of filtering, trials, pagination and votes.
-- The local tracker can add, replace or remove entries between runs.
return function(ns)
    local G = ns.Community
    G.imports = {}
    G.entries = {
        { discussion = 12, author = "Example", key = "PRIEST", name = "Sample 1", class = "PRIEST",
            code = "1;pPM2;pW300;pX-400" },
        { discussion = 13, author = "Example", key = "FIVE", name = "Sample 2",
            code = "1;pE0;ySP1;ySO1" },
        { discussion = 17, author = "Example", key = "SOLO", name = "Sample 3",
            code = "1;pBT'Minimalist;pFF'Expressway" },
        { discussion = 12, author = "Example", key = "RAID", name = "Sample raid", class = "PRIEST",
            raid = true, code = "3;bCW104;bX-1181" },
    }
end
