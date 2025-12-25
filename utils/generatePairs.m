function pairs = generatePairs(nItems)
% generatePairs
% ----------------------------------------------
% Build unique pairs (i,j) for items 1..nItems
% Output: matrix (K x 2) where K = nItems choose 2
%
% Example:
% pairs = generatePairs(7);
% pairs =
%     1  2
%     1  3
%     1  4
%     ...
%     6  7

    pairs = [];
    for i = 1:nItems-1
        for j = i+1:nItems
            pairs = [pairs; i j];
        end
    end

end
