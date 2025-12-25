function drawPromptWithBold(win, prompt, xCenter, yTop, color, maxWidth, lineSpacing, boldWords)
% drawPromptWithBold  Draw wrapped prompt with selected words in bold.

    if nargin < 7 || isempty(lineSpacing)
        lineSpacing = 1.2;
    end
    if nargin < 8
        boldWords = {};
    end

    words = regexp(prompt, '\s+', 'split');
    if isempty(words)
        return;
    end

    spaceBounds = Screen('TextBounds', win, ' ');
    spaceW = spaceBounds(3) - spaceBounds(1);
    lineBounds = Screen('TextBounds', win, 'X');
    lineH = lineBounds(4) - lineBounds(2);

    lines = {};
    widths = [];
    cur = {};
    curW = 0;

    for i = 1:numel(words)
        w = words{i};
        bounds = Screen('TextBounds', win, w);
        wW = bounds(3) - bounds(1);
        addW = wW;
        if ~isempty(cur)
            addW = addW + spaceW;
        end
        if ~isempty(cur) && (curW + addW) > maxWidth
            lines{end+1} = cur; %#ok<AGROW>
            widths(end+1) = curW; %#ok<AGROW>
            cur = {w};
            curW = wW;
        else
            if isempty(cur)
                cur = {w};
                curW = wW;
            else
                cur{end+1} = w; %#ok<AGROW>
                curW = curW + spaceW + wW;
            end
        end
    end
    if ~isempty(cur)
        lines{end+1} = cur; %#ok<AGROW>
        widths(end+1) = curW; %#ok<AGROW>
    end

    oldStyle = Screen('TextStyle', win);

    for li = 1:numel(lines)
        lineWords = lines{li};
        x = xCenter - widths(li) / 2;
        y = yTop + (li - 1) * lineH * lineSpacing;
        for wi = 1:numel(lineWords)
            w = lineWords{wi};
            key = lower(regexprep(w, '[^a-z]', ''));
            if any(strcmp(key, boldWords))
                Screen('TextStyle', win, 1);
            else
                Screen('TextStyle', win, 0);
            end
            Screen('DrawText', win, w, x, y, color);
            bounds = Screen('TextBounds', win, w);
            x = x + (bounds(3) - bounds(1));
            if wi < numel(lineWords)
                x = x + spaceW;
            end
        end
    end

    Screen('TextStyle', win, oldStyle);
end
