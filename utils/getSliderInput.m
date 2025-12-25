function [rating, rt, goBack] = getSliderInput(win, prompt, layoutFunc, layout, allowGoBack)
% getSliderInput  Old-project style slider with anchors (0-100), shared look & feel.
%   win        Psychtoolbox window handle
%   prompt     Text shown above the slider
%   layoutFunc Function handle to redraw the underlying scene (images, etc.)
%   layout     Optional struct with yPrompt, yBarTop, yNum, yAnchors overrides
%   allowGoBack If true, Shift returns to the decision step

    if nargin < 3 || isempty(layoutFunc)
        layoutFunc = @() Screen('FillRect', win, WhiteIndex(win));
    end

    winRect = Screen('Rect', win);
    defaults = struct( ...
        'yBarTop',   winRect(4)*0.78, ...
        'yAnchors',  winRect(4)*0.88, ...
        'yNum',      winRect(4)*0.84, ...
        'yPrompt',   winRect(4)*0.66);   % prompt sits above the bar, below images
    if nargin < 4 || isempty(layout)
        layout = defaults;
    else
        layout = applyLayoutDefaults(layout, defaults);
    end
    if nargin < 5 || isempty(allowGoBack)
        allowGoBack = false;
    end

    white = [255 255 255];
    black = [0 0 0];
    bw    = winRect(3)*0.7;
    x0    = winRect(3)*0.15;
    barH  = 0.02*winRect(4);
    labels = {'Not at all','A little','Moderately','Very','Extremely'};

    rating = 50;
    rt = NaN;
    goBack = false;
    ShowCursor;
    tStart = GetSecs;

    persistent keyLeft keyRight keyEnter keyShift
    if isempty(keyLeft)
        KbName('UnifyKeyNames');
        keyLeft  = KbName('LeftArrow');
        keyRight = KbName('RightArrow');
        keyEnter = getEnterKeysLocal();
        keyShift = getShiftKeysLocal();
    end

    promptSize = 22;

    while true
        layoutFunc();

        % Prompt above the slider with wrapping and smaller font
        promptY = min(layout.yPrompt, layout.yBarTop - 0.06*winRect(4));
        oldSzPrompt = Screen('TextSize', win);
        Screen('TextSize', win, promptSize);
        boldWords = {};
        if contains(lower(prompt), 'how difficult was it to choose')
            boldWords = {'difficult','choose'};
        elseif contains(lower(prompt), 'how much do you like')
            boldWords = {'like'};
        end
        if ~isempty(boldWords)
            drawPromptWithBold(win, prompt, winRect(3)/2, promptY, black, winRect(3)*0.84, 1.3, boldWords);
        else
            DrawFormattedText(win, prompt, 'center', promptY, black, 70, [], [], 1.3, [], ...
                [winRect(3)*0.08, promptY-60, winRect(3)*0.92, promptY+120]);
        end
        Screen('TextSize', win, oldSzPrompt);

        Screen('FillRect', win, black, [x0 layout.yBarTop x0+bw layout.yBarTop+barH]);
        xVal = x0 + (rating/100) * bw;
        yC = layout.yBarTop + barH/2;
        knobR = max(8, round(0.018 * winRect(4)));
        Screen('FillOval', win, [0 0 255], [xVal-knobR yC-knobR xVal+knobR yC+knobR]);

        DrawFormattedText(win, sprintf('%d', round(rating)), 'center', layout.yNum, black);

        oldSz = Screen('TextSize', win);
        Screen('TextSize', win, 20);
        for i = 0:4
            xi = x0 + (i*0.25) * bw;
            Screen('DrawLine', win, white, xi, layout.yBarTop, xi, layout.yBarTop+barH, 2);
            DrawFormattedText(win, labels{i+1}, 'center', layout.yAnchors, black, [], [], [], [], [], ...
                [xi-90, layout.yAnchors, xi+90, layout.yAnchors+0.06*winRect(4)]);
        end
        Screen('TextSize', win, oldSz);

        Screen('Flip', win);

        [down, ~, keyCode] = KbCheck;
        checkForEscape(keyCode);
        if down
            if any(keyCode(keyLeft))
                rating = max(0, rating-1);
            elseif any(keyCode(keyRight))
                rating = min(100, rating+1);
            elseif isEnter(keyCode, keyEnter)
                rt = GetSecs - tStart;
                KbReleaseWait;
                break;
            elseif allowGoBack && isShift(keyCode, keyShift)
                goBack = true;
                KbReleaseWait;
                break;
            end
        end

        [mx, my, buttons] = GetMouse(win);
        inBar = (mx >= x0 && mx <= x0+bw && my >= layout.yBarTop-0.04*winRect(4) && my <= layout.yBarTop+barH+0.04*winRect(4));
        if any(buttons) && inBar
            rating = min(100, max(0, 100 * (mx - x0) / bw));
        end

        WaitSecs(0.004);
    end
end

function layoutOut = applyLayoutDefaults(layoutIn, defaults)
    layoutOut = defaults;
    names = fieldnames(defaults);
    for k = 1:numel(names)
        nm = names{k};
        if isfield(layoutIn, nm) && ~isempty(layoutIn.(nm))
            layoutOut.(nm) = layoutIn.(nm);
        end
    end
end

function tf = isEnter(keyCode, enterIdx)
    tf = false;
    if nargin < 2 || isempty(enterIdx), return; end
    enterIdx = enterIdx(isfinite(enterIdx) & enterIdx <= numel(keyCode));
    if isempty(enterIdx), return; end
    tf = any(keyCode(enterIdx));
end

function idx = getEnterKeysLocal()
    idx = [];
    try KbName('UnifyKeyNames'); catch, end
    for nm = {'Return','Enter'}
        try
            k = KbName(nm{1});
            idx = unique([idx(:); k(:)]);
        catch
        end
    end
    idx = idx(isfinite(idx));
end

function idx = getShiftKeysLocal()
    idx = [];
    try KbName('UnifyKeyNames'); catch, end
    for nm = {'LeftShift','RightShift'}
        try
            k = KbName(nm{1});
            idx = unique([idx(:); k(:)]);
        catch
        end
    end
    idx = idx(isfinite(idx));
end

function tf = isShift(keyCode, shiftIdx)
    tf = false;
    if nargin < 2 || isempty(shiftIdx), return; end
    shiftIdx = shiftIdx(isfinite(shiftIdx) & shiftIdx <= numel(keyCode));
    if isempty(shiftIdx), return; end
    tf = any(keyCode(shiftIdx));
end
