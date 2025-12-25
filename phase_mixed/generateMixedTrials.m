function mixed = generateMixedTrials(pairs_backpack, pairs_notebook, nSelf, nAlgo)
% generateMixedTrials
% -----------------------------------------------------
% Build mixed-phase trials (Self + Algorithm)
% Inputs:
%   pairs_backpack  : pairs matrix (Kx2)
%   pairs_notebook  : pairs matrix (Kx2)
%   nSelf           : number of Self trials per category (e.g., 6)
%   nAlgo           : number of Algorithm trials per category (e.g., 6)
%
% Output:
%   mixed : struct array containing:
%       .category
%       .pair
%       .type   ('self' or 'algo')
%
% -----------------------------------------------------

    mixed = [];

    % ==== Backpack ====
    if (nSelf + nAlgo) > size(pairs_backpack,1)
        error('Requested mixed trials exceed available unique pairs for backpack.');
    end
    idx = randperm(size(pairs_backpack,1), nSelf + nAlgo);
    for t = 1:(nSelf+nAlgo)
        entry.category = "backpack";
        entry.pair     = pairs_backpack(idx(t),:);

        if t <= nSelf
            entry.type = "self";
        else
            entry.type = "algo";
        end

        mixed = [mixed; entry];
    end

    % ==== Notebook ====
    if (nSelf + nAlgo) > size(pairs_notebook,1)
        error('Requested mixed trials exceed available unique pairs for notebook.');
    end
    idx = randperm(size(pairs_notebook,1), nSelf + nAlgo);
    for t = 1:(nSelf+nAlgo)
        entry.category = "notebook";
        entry.pair     = pairs_notebook(idx(t),:);

        if t <= nSelf
            entry.type = "self";
        else
            entry.type = "algo";
        end

        mixed = [mixed; entry];
    end

    % ==== Shuffle Final ====
    mixed = mixed(randperm(length(mixed)));

end
