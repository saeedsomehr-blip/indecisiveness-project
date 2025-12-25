function model = updatePreferenceModel(model, winnerIdx, loserIdx, liking, indecision)
% updatePreferenceModel (Adaptive + Using Helper Functions)
% -------------------------------------------------------------------
% Includes:
%   - Bradley–Terry probability
%   - Adaptive learning using:
%         computeGapFromIndecision
%         computeLikingLikelihood
%         computeObservationInfo
%   - Bayesian sigma shrink
%   - Optional regularization
%   - Optional soft-transitive graph update
% -------------------------------------------------------------------

    % ----- Input sanitization -----
    liking     = max(min(liking,100), 0);
    indecision = max(min(indecision,100), 0);

    mu    = model.mu(:);
    sigma = model.sigma(:);
    hyper = model.hyper;

    % ----- Defaults -----
    if ~isfield(hyper,'etaMu'),    hyper.etaMu = 0.3; end
    if ~isfield(hyper,'etaSigma'), hyper.etaSigma = 0.05; end
    if ~isfield(hyper,'sigmaMin'), hyper.sigmaMin = 0.1; end
    if ~isfield(hyper,'useRegularization'), hyper.useRegularization = true; end
    if ~isfield(hyper,'likeAnchorScale'), hyper.likeAnchorScale = 2.0; end
    if ~isfield(hyper,'ratingSigma'), hyper.ratingSigma = 1.0; end
    if ~isfield(hyper,'gapK'), hyper.gapK = hyper.likeAnchorScale / 100; end
    if ~isfield(hyper,'etaTrans'), hyper.etaTrans = 0.1 * hyper.etaMu; end
    if ~isfield(hyper,'etaTransSigma'), hyper.etaTransSigma = 0.1 * hyper.etaSigma; end
    if ~isfield(hyper,'maxTransDelta'), hyper.maxTransDelta = 3; end

    etaMu    = hyper.etaMu;
    etaSigma = hyper.etaSigma;
    sigmaMin = hyper.sigmaMin;

    % ---------------------------------------------------------
    % 1) Bradley–Terry probability
    % ---------------------------------------------------------
    diff = mu(winnerIdx) - mu(loserIdx);
    if isfield(hyper,'choiceTau')
        tau = hyper.choiceTau;
    else
        tau = 1;
    end
    d = diff / tau;
    pBT  = 1 / (1 + exp(-d));
    pBT  = min(max(pBT, 1e-6), 1 - 1e-6);
    surprise = 4 * pBT * (1 - pBT);

    % ---------------------------------------------------------
    % 2) Helper-based signals
    % ---------------------------------------------------------
    u_like = computeLikingLikelihood(liking);         % -1..+1
    info   = computeObservationInfo(liking, indecision);  % 0..1

    % ---------------------------------------------------------
    % 3) Adaptive learning rate (uncertainty-scaled)
    % ---------------------------------------------------------
    trust = sigma(winnerIdx) + sigma(loserIdx); % 0.2..2

    % ---------------------------------------------------------
    % 4) Unified probabilistic update: choice + rating
    % ---------------------------------------------------------
    g = (1 - pBT) / tau; % gradient of log-sigmoid for winner
    etaBase  = etaMu * trust;

    deltaWinner = etaBase * g;
    deltaLoser  = -etaBase * g;

    mu(winnerIdx) = mu(winnerIdx) + deltaWinner;
    mu(loserIdx)  = mu(loserIdx)  + deltaLoser;

    % Rating update (Kalman-style, constant rating noise)
    targetMu = hyper.likeAnchorScale * u_like;
    sigmaW2 = sigma(winnerIdx)^2;
    ratingSigma2 = hyper.ratingSigma^2;
    K = sigmaW2 / (sigmaW2 + ratingSigma2);
    mu(winnerIdx) = mu(winnerIdx) + K * (targetMu - mu(winnerIdx));
    sigma(winnerIdx) = max(sigmaMin, sqrt(max((1 - K) * sigmaW2, 0)));

    % Indecision-derived pseudo-rating for loser (HalfNormal gap)
    [gapMean, gapVar] = computeGapFromIndecision(liking, indecision, hyper);
    targetLoserMu = targetMu - gapMean;
    sigmaL2 = sigma(loserIdx)^2;
    pseudoVar = max(gapVar, eps);
    K_l = sigmaL2 / (sigmaL2 + pseudoVar);
    K_l = min(max(K_l, 0), 1);
    mu(loserIdx) = mu(loserIdx) + K_l * (targetLoserMu - mu(loserIdx));
    sigma(loserIdx) = max(sigmaMin, sqrt(max((1 - K_l) * sigmaL2, 0)));

    % ---------------------------------------------------------
    % 5) Update sigma
    % ---------------------------------------------------------
    effInfo = 0.6 * surprise + 0.4 * info;

    dSigmaWinner = etaSigma * effInfo * (sigma(winnerIdx) - sigmaMin);
    dSigmaLoser  = etaSigma * effInfo * (sigma(loserIdx)  - sigmaMin);

    sigma(winnerIdx) = max(sigmaMin, sigma(winnerIdx) - dSigmaWinner);
    sigma(loserIdx)  = max(sigmaMin, sigma(loserIdx) - dSigmaLoser);

    % ---------------------------------------------------------
    % 6) Transitive pseudo-updates (soft evidence)
    % ---------------------------------------------------------
    if isfield(model,'graph') && isfield(model.graph,'count')
        prevCount = model.graph.count;
        model.graph = applyTransitiveUpdate(model.graph, winnerIdx, loserIdx);
        deltaCount = model.graph.count - prevCount;
        [ii, jj, dv] = find(deltaCount > 0);
        if ~isempty(dv)
            acc = accumarray([ii; jj], [dv; dv], [numel(mu), 1], @sum, 0);
        else
            acc = zeros(numel(mu), 1);
        end

        if ~isempty(ii)
            for k = 1:numel(ii)
                i = ii(k);
                j = jj(k);
                diffT = mu(i) - mu(j);
                pT = 1 / (1 + exp(-diffT));
                trustT = 0.5 * (sigma(i) + sigma(j));
                mult = min(dv(k), hyper.maxTransDelta);
                etaT = hyper.etaTrans * trustT * mult;
                step = etaT * (1 - pT);
                mu(i) = mu(i) + step;
                mu(j) = mu(j) - step;
            end
        end

        % light sigma shrink for items involved in implied relations
        if any(acc > 0)
            scale = min(acc, hyper.maxTransDelta);
            shrink = hyper.etaTransSigma .* scale .* (sigma - sigmaMin);
            sigma = max(sigmaMin, sigma - shrink);
        end
    end

    % ---------------------------------------------------------
    % 7) Regularize + Normalize
    % ---------------------------------------------------------
    mu = normalizeMu(mu);

    if hyper.useRegularization
        mu = regularizeMu(mu);
    end

    % ---------------------------------------------------------
    % 8) Save updates back to model
    % ---------------------------------------------------------
    model.mu    = mu;
    model.sigma = sigma;
    model.hyper = hyper;

    % update pair counts
    if isfield(model,'pairCounts')
        model.pairCounts(winnerIdx, loserIdx) = model.pairCounts(winnerIdx, loserIdx) + 1;
        model.pairCounts(loserIdx,  winnerIdx) = model.pairCounts(winnerIdx, loserIdx);
    end

    % trial
    if isfield(model,'trial')
        model.trial = model.trial + 1;
    end

end
