function showFixation(win, winRect, duration)
% showFixation  Display a fixation cross on a white background.

    if nargin < 3 || isempty(duration)
        duration = 0.5;
    end

    rect = winRect;
    if isempty(rect)
        rect = Screen('Rect', win);
    end

    white = WhiteIndex(win);
    black = BlackIndex(win);
    [cx, cy] = RectCenter(rect);

    Screen('FillRect', win, white);
    crossSize = 15;
    Screen('DrawLine', win, black, cx - crossSize, cy, cx + crossSize, cy, 4);
    Screen('DrawLine', win, black, cx, cy - crossSize, cx, cy + crossSize, 4);
    Screen('Flip', win);
    WaitSecs(duration);
end
