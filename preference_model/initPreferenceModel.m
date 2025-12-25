function model = initPreferenceModel(nItems, varargin)
% initPreferenceModel (Final + Clean Version)
% -------------------------------------------------------------
% Builds a preference model for n items with hyperparameters:
%   - learning rates for mu and sigma
%   - initial uncertainty
%   - regularization
%   - penalty for repeated pairs
%
% Inputs:
%   nItems : number of items
%   hyperparamsStruct (optional): overrides defaults
%
% Output:
%   model : struct with fields mu, sigma, hyper, pairCounts, trial
% -------------------------------------------------------------

    % ---------------------------------------------------------
    % 0) Optional user hyperparameters
    % ---------------------------------------------------------
    if nargin >= 2 && ~isempty(varargin{1})
        userHyper = varargin{1};
    else
        userHyper = struct();
    end

    % ---------------------------------------------------------
    % 1) Default hyperparameters
    % ---------------------------------------------------------
    hyper = struct();

    % Learning rate for utility updates
    hyper.etaMu      = 0.3;
    % Learning rate for uncertainty updates
    hyper.etaSigma   = 0.3;
    % Rating noise (unipolar liking)
    hyper.ratingSigma = 0.12;
    % Liking anchor scale (for mapping rating to utility)
    hyper.likeAnchorScale = 2.0;
    % Initial uncertainty
    hyper.sigma0     = 1.0;
    % Minimum sigma
    hyper.sigmaMin   = 0.1;
    % Repetition penalty for pairs
    hyper.alphaPairPenalty = 0.5;
    % Optional mu range (unused)
    hyper.muRange    = [];
    % Enable regularization
    hyper.useRegularization = true;
    % Gap evidence parameters (indecision -> HalfNormal gap scale)
    hyper.gapK = hyper.likeAnchorScale / 100;
    hyper.gapDeltaMin = 0.20;
    hyper.gapDeltaMax = 1.40;
    hyper.gapSigma = 0.25;
    hyper.gapLambda0 = 0.20;
    % Recenter schedule (0 = never during updates)
    hyper.recenterEvery = 0;
    % Recenter once at the end of Phase 1
    hyper.recenterAtEnd = true;
    % Early stopping parameters
    hyper.stopMinTrialsPerCategory = 12;
    hyper.stopTauEps = 0.03;
    hyper.stopWindow = 5;
    hyper.stopEIG = 0.02;
    hyper.stopSigmaThreshold = 0.25;
    hyper.stopUthreshold = 0.15;
    hyper.stopMargin = 0.15;
    hyper.stopPassFrac = 0.85;
    hyper.stopMinPairsForFrac = 6;
    hyper.stopMaxPairsToCheck = 30;
    % Category selection (top-k info + fairness)
    hyper.categoryTopK = 5;
    hyper.categoryFairLambda = 0.15;
    hyper.categorySoftmaxTau = 0.2;
    hyper.categoryForceGap = 2;

    % ---------------------------------------------------------
    % 2) Apply user overrides
    % ---------------------------------------------------------
    fields = fieldnames(userHyper);
    for k = 1:numel(fields)
        hyper.(fields{k}) = userHyper.(fields{k});
    end

    % ---------------------------------------------------------
    % 3) Build model struct
    % ---------------------------------------------------------
    model              = struct();
    model.nItems       = nItems;

    % Utility values (initialized to zero)
    model.mu           = zeros(nItems,1);

    % Uncertainty values (initialized to sigma0)
    model.sigma        = hyper.sigma0 * ones(nItems,1);

    % Pair exposure counts
    model.pairCounts   = zeros(nItems, nItems);

    % Trial counter
    model.trial        = 0;
    % Ranking stability tracking
    model.prevRank     = [];
    model.rankStabilityHistory = [];

    % Store hyperparameters
    model.hyper        = hyper;
end
