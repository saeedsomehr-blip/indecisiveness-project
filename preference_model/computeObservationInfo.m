function info = computeObservationInfo(~, ~)
% computeObservationInfo (CONSTANT)
% -----------------------------------------------------------
% Returns the "information value" of an observation (0..1).
%
% Interpretation:
%   - Liking is treated as calibration only (not reliability)
%
% Used exclusively for sigma-updates in updatePreferenceModel.
% -----------------------------------------------------------

    info = 1;

end
