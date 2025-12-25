function mu = normalizeMu(mu)
% normalizeMu
% ----------------------------------------------------------
% Normalize mu vector by subtracting the mean.
% mu vector always has zero mean.
% ----------------------------------------------------------

    mu = mu - mean(mu);

end
