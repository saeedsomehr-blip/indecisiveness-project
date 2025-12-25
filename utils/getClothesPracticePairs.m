function pairs = getClothesPracticePairs(nItems, nPairs, forcedPairs)
% getClothesPracticePairs  Random practice pairs for clothes images.
    if nargin < 1 || isempty(nItems)
        nItems = 8;
    end
    if nargin < 2 || isempty(nPairs)
        nPairs = 4;
    end
    if nargin < 3
        forcedPairs = [];
    end
    if nItems < 4
        error('Need at least 4 images to create practice pairs.');
    end

    allPairs = generatePairs(nItems);

    if ~isempty(forcedPairs)
        forcedPairs = unique(sort(forcedPairs, 2), 'rows');
        forcedCount = size(forcedPairs, 1);
    else
        forcedCount = 0;
    end

    if forcedCount > nPairs
        error('forcedPairs exceeds requested nPairs.');
    end

    % Remove forced pairs from pool
    if forcedCount > 0
        keepMask = true(size(allPairs, 1), 1);
        for k = 1:forcedCount
            pair = forcedPairs(k, :);
            keepMask = keepMask & ~(all(allPairs == pair, 2));
        end
        pool = allPairs(keepMask, :);
    else
        pool = allPairs;
    end

    poolCount = size(pool, 1);
    need = nPairs - forcedCount;
    if need > poolCount
        error('Not enough pairs available for practice selection.');
    end

    order = randperm(poolCount, need);
    pairs = [forcedPairs; pool(order, :)];
end
