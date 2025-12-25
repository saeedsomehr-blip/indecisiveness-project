function [gapMean, gapVar] = computeGapFromIndecision(liking, indecision, hyper)
% computeGapFromIndecision  Estimate winner-loser gap from indecision.
%
% Uses HalfNormal scale s = gapK * liking * (1 - indecision/100).
% Returns mean and variance in model units.

    liking = max(min(liking, 100), 0);
    indecision = max(min(indecision, 100), 0);

    if ~isfield(hyper, 'gapK') || isempty(hyper.gapK)
        if isfield(hyper, 'likeAnchorScale') && ~isempty(hyper.likeAnchorScale)
            gapK = hyper.likeAnchorScale / 100;
        else
            gapK = 0.02;
        end
    else
        gapK = hyper.gapK;
    end

    d = indecision / 100;
    s = gapK * liking * (1 - d);
    s = max(s, 0);

    gapMean = sqrt(2 / pi) * s;
    gapVar = (1 - 2 / pi) * (s ^ 2);
end
