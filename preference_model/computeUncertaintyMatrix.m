function Umat = computeUncertaintyMatrix(model)
% computeUncertaintyMatrix  Pairwise uncertainty proxy for early stopping.
% Uses the same EIG-style proxy as selectNextPair.

    mu = model.mu(:);
    sigma = model.sigma(:);
    nItems = numel(mu);

    Umat = zeros(nItems, nItems);
    for i = 1:nItems
        for j = 1:nItems
            if i == j
                continue;
            end
            diff = mu(i) - mu(j);
            p = 1 / (1 + exp(-diff));
            var_pair = sigma(i)^2 + sigma(j)^2;
            Umat(i, j) = p * (1 - p) * var_pair;
        end
    end
end
