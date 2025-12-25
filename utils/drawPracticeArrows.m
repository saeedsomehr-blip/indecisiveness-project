function drawPracticeArrows(win, leftRect, rightRect, winRect)
% drawPracticeArrows  Draw left/right arrows under images for practice trials.
    black = [0 0 0];
    y = max(leftRect(4), rightRect(4)) + round(0.03 * winRect(4));
    y = min(y, winRect(4) * 0.92);

    arrowLen = round(0.05 * winRect(3));
    headSize = round(0.012 * winRect(3));
    lw = 3;

    xLeft = (leftRect(1) + leftRect(3)) / 2;
    xRight = (rightRect(1) + rightRect(3)) / 2;

    % Left arrow
    Screen('DrawLine', win, black, xLeft + arrowLen/2, y, xLeft - arrowLen/2, y, lw);
    Screen('DrawLine', win, black, xLeft - arrowLen/2, y, xLeft - arrowLen/2 + headSize, y - headSize, lw);
    Screen('DrawLine', win, black, xLeft - arrowLen/2, y, xLeft - arrowLen/2 + headSize, y + headSize, lw);

    % Right arrow
    Screen('DrawLine', win, black, xRight - arrowLen/2, y, xRight + arrowLen/2, y, lw);
    Screen('DrawLine', win, black, xRight + arrowLen/2, y, xRight + arrowLen/2 - headSize, y - headSize, lw);
    Screen('DrawLine', win, black, xRight + arrowLen/2, y, xRight + arrowLen/2 - headSize, y + headSize, lw);
end
