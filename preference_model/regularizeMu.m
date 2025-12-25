function mu = regularizeMu(mu)
% regularizeMu
% ----------------------------------------------------------
% Clamp mu to a fixed range to prevent blow-up.
% This version is simple and stable.
% (Can be extended to Laplacian / priors later)
% ----------------------------------------------------------

    maxRange = 3;   % mu in range [-3, +3]

    mu = max(min(mu, maxRange), -maxRange);

end
