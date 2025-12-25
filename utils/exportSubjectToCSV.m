function exportSubjectToCSV(matFile, participantID, outCSV)
% exportSubjectToCSV
% matFile: .mat filename (e.g., 'experiment_data_2025_01_01_12_00_00.mat')
% participantID: number or string for subject ID
% outCSV: output CSV filename (e.g., 'sub01.csv')

    S = load(matFile, 'frostScore', 'resultsPhaseMixed', 'mixedTrials');

    frostScore = S.frostScore;
    R = S.resultsPhaseMixed;
    M = S.mixedTrials;

    nTrials = length(M);

    participant = repmat(string(participantID), nTrials, 1);
    condition  = strings(nTrials,1);
    category   = strings(nTrials,1);
    satisfaction = zeros(nTrials,1);
    trial_indecision = zeros(nTrials,1);

    for t = 1:nTrials
        category(t) = M(t).category;   % "backpack" or "notebook"
        condition(t) = M(t).type;      % "self" or "algo"

        satisfaction(t)   = R.liking(t);
        trial_indecision(t) = R.indecision(t);
    end

    frost = frostScore * ones(nTrials,1);

    T = table(participant, condition, category, satisfaction, trial_indecision, frost);

    writetable(T, outCSV);
    fprintf('Saved %s\n', outCSV);
end
