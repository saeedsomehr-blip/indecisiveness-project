function u_liking = computeLikingLikelihood(liking)
% computeLikingLikelihood (FINAL VERSION)
% -----------------------------------------------------------
% Convert liking rating (0–100) into a smooth utility shift.
%
% Desired properties:
%   - centered around 0 (liking=50 → 0)
%   - smoothly increasing
%   - bounded in [-1, +1]
%   - sensitive around the middle (psychophysically realistic)
%
% Formula:
%   map liking → [-3, +3], then pass through tanh
%   u = tanh( mapped_value )
% -----------------------------------------------------------

    liking = max(min(liking,100),0);

    % map 0..100 → -3..+3
    x = (liking - 50) / 50 * 3;

    % smooth non-linear transform
    u_liking = tanh(x);   % output: -1 .. +1

end
