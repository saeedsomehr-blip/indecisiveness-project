function exportPhase1Diagnostics(resultsPhase1, pics, participantID, outputDir)
% exportPhase1Diagnostics
% -------------------------------------------------------------------------
% Creates Phase 1 diagnostics:
%   - ranking.html (items sorted by mu with thumbnails + mu/sigma)
%   - debug_trials.csv (mu/sigma before/after + deltas per trial/item)
%   - mu_hist_*.csv / sigma_hist_*.csv (trial x item matrices)
%   - mu_hist.png (heatmaps)
% -------------------------------------------------------------------------

    if nargin < 2
        error('exportPhase1Diagnostics requires resultsPhase1 and pics.');
    end

    if nargin < 3 || isempty(participantID)
        participantID = 'anon';
    end

    rootDir = fileparts(fileparts(mfilename('fullpath')));
    if nargin < 4 || isempty(outputDir)
        outputDir = fullfile(rootDir, 'phase1_outputs');
    end
    participantID = sanitizeIdLocal(participantID);
    outputDir = fullfile(outputDir, participantID);

    if ~exist(outputDir, 'dir')
        mkdir(outputDir);
    end

    categories = fieldnames(pics);

    % Determine how many trials were actually run
    if isfield(resultsPhase1, 'actualTrials') && ~isempty(resultsPhase1.actualTrials)
        nTrials = resultsPhase1.actualTrials;
    else
        nTrials = numel(resultsPhase1.trial);
    end

    muHistByCat = struct();
    sigmaHistByCat = struct();

    % Build history matrices and save CSVs
    for c = 1:numel(categories)
        cat = categories{c};
        muField = ['muHistory_' cat];
        sigmaField = ['sigmaHistory_' cat];

        if ~isfield(resultsPhase1, muField) || ~isfield(resultsPhase1, sigmaField)
            continue;
        end

        muRaw = resultsPhase1.(muField);
        sigmaRaw = resultsPhase1.(sigmaField);

        nTrialsUse = min(nTrials, size(muRaw, 2));
        mu_hist = muRaw(:, 1:nTrialsUse)';
        sigma_hist = sigmaRaw(:, 1:nTrialsUse)';

        muHistByCat.(cat) = mu_hist;
        sigmaHistByCat.(cat) = sigma_hist;

        % Save mu/sigma history matrices as CSV
        itemCols = cellstr(compose("item%d", 1:size(mu_hist, 2)));
        Tmu = array2table(mu_hist, 'VariableNames', itemCols);
        Tmu = addvars(Tmu, (1:nTrialsUse)', 'Before', 1, 'NewVariableNames', 'trial');
        writetable(Tmu, fullfile(outputDir, ['mu_hist_' cat '.csv']));

        Tsigma = array2table(sigma_hist, 'VariableNames', itemCols);
        Tsigma = addvars(Tsigma, (1:nTrialsUse)', 'Before', 1, 'NewVariableNames', 'trial');
        writetable(Tsigma, fullfile(outputDir, ['sigma_hist_' cat '.csv']));
    end

    % Write debug trial log (per item per trial, for the active category)
    writeDebugTrials(resultsPhase1, pics, muHistByCat, sigmaHistByCat, nTrials, outputDir);

    % Write ranking HTML + PDF
    writeRankingHtml(resultsPhase1, pics, outputDir, rootDir);
    writeRankingPdf(resultsPhase1, pics, outputDir, rootDir);
    writeTrialsPdf(resultsPhase1, pics, muHistByCat, sigmaHistByCat, nTrials, outputDir, rootDir);

    % Save mu history heatmap
    saveMuHistoryPlot(muHistByCat, outputDir);
end

function writeDebugTrials(resultsPhase1, pics, muHistByCat, sigmaHistByCat, nTrials, outputDir)
    totalRows = 0;
    for t = 1:nTrials
        cat = string(resultsPhase1.category(t));
        if strlength(cat) == 0 || ~isfield(pics, char(cat))
            continue;
        end
        totalRows = totalRows + numel(pics.(char(cat)).paths);
    end

    trialCol = zeros(totalRows, 1);
    categoryCol = strings(totalRows, 1);
    itemCol = zeros(totalRows, 1);
    muBeforeCol = zeros(totalRows, 1);
    muAfterCol = zeros(totalRows, 1);
    deltaMuCol = zeros(totalRows, 1);
    sigmaBeforeCol = zeros(totalRows, 1);
    sigmaAfterCol = zeros(totalRows, 1);
    deltaSigmaCol = zeros(totalRows, 1);
    iCol = zeros(totalRows, 1);
    jCol = zeros(totalRows, 1);
    winnerCol = zeros(totalRows, 1);
    loserCol = zeros(totalRows, 1);
    likingCol = zeros(totalRows, 1);
    indecisionCol = zeros(totalRows, 1);

    row = 0;
    for t = 1:nTrials
        catStr = string(resultsPhase1.category(t));
        if strlength(catStr) == 0
            continue;
        end
        cat = char(catStr);

        if ~isfield(muHistByCat, cat) || ~isfield(sigmaHistByCat, cat)
            continue;
        end

        mu_hist = muHistByCat.(cat);
        sigma_hist = sigmaHistByCat.(cat);
        if t > size(mu_hist, 1)
            continue;
        end

        nItems = size(mu_hist, 2);

        mu_after = mu_hist(t, :);
        sigma_after = sigma_hist(t, :);

        if t == 1
            mu_before = zeros(1, nItems);
            sigma_before = getSigma0(resultsPhase1, cat) * ones(1, nItems);
        else
            mu_before = mu_hist(t - 1, :);
            sigma_before = sigma_hist(t - 1, :);
        end

        delta_mu = mu_after - mu_before;
        delta_sigma = sigma_after - sigma_before;

        iIdx = resultsPhase1.i(t);
        jIdx = resultsPhase1.j(t);
        winIdx = resultsPhase1.winner(t);
        loseIdx = iIdx + jIdx - winIdx;

        for k = 1:nItems
            row = row + 1;
            trialCol(row) = t;
            categoryCol(row) = catStr;
            itemCol(row) = k;
            muBeforeCol(row) = mu_before(k);
            muAfterCol(row) = mu_after(k);
            deltaMuCol(row) = delta_mu(k);
            sigmaBeforeCol(row) = sigma_before(k);
            sigmaAfterCol(row) = sigma_after(k);
            deltaSigmaCol(row) = delta_sigma(k);
            iCol(row) = iIdx;
            jCol(row) = jIdx;
            winnerCol(row) = winIdx;
            loserCol(row) = loseIdx;
            likingCol(row) = resultsPhase1.liking(t);
            indecisionCol(row) = resultsPhase1.indecision(t);
        end
    end

    T = table(trialCol, categoryCol, itemCol, ...
        muBeforeCol, muAfterCol, deltaMuCol, ...
        sigmaBeforeCol, sigmaAfterCol, deltaSigmaCol, ...
        iCol, jCol, winnerCol, loserCol, likingCol, indecisionCol);

    writetable(T, fullfile(outputDir, 'debug_trials.csv'));
end

function writeRankingHtml(resultsPhase1, pics, outputDir, rootDir)
    outPath = fullfile(outputDir, 'ranking.html');
    relPrefix = computeRelativePrefix(outputDir, rootDir);

    fid = fopen(outPath, 'w');
    if fid == -1
        warning('Could not write ranking.html to %s', outPath);
        return;
    end

    fprintf(fid, '<!doctype html>\n<html lang="en">\n<head>\n');
    fprintf(fid, '<meta charset="utf-8">\n');
    fprintf(fid, '<title>Phase 1 Ranking</title>\n');
    fprintf(fid, '<style>\n');
    fprintf(fid, 'body{font-family:Arial,Helvetica,sans-serif;margin:24px;color:#222;background:#fafafa;}\n');
    fprintf(fid, 'h2{margin-top:28px;border-bottom:1px solid #ddd;padding-bottom:6px;}\n');
    fprintf(fid, 'table{border-collapse:collapse;width:100%%;margin-top:12px;}\n');
    fprintf(fid, 'th,td{border:1px solid #ddd;padding:8px;text-align:left;}\n');
    fprintf(fid, 'th{background:#f0f0f0;}\n');
    fprintf(fid, 'img{width:120px;height:auto;border-radius:6px;box-shadow:0 1px 4px rgba(0,0,0,0.12);}\n');
    fprintf(fid, '</style>\n</head>\n<body>\n');
    fprintf(fid, '<h1>Phase 1 Ranking (by mu)</h1>\n');

    categories = fieldnames(pics);
    for c = 1:numel(categories)
        cat = categories{c};
        if ~isfield(resultsPhase1, 'modelFinal') || ~isfield(resultsPhase1.modelFinal, cat)
            continue;
        end

        model = resultsPhase1.modelFinal.(cat);
        mu = model.mu(:);
        sigma = model.sigma(:);
        paths = pics.(cat).paths;

        [muSorted, idx] = sort(mu, 'descend');

        fprintf(fid, '<h2>%s</h2>\n', cat);
        fprintf(fid, '<table>\n<thead><tr><th>Rank</th><th>Thumbnail</th><th>Item</th><th>mu</th><th>sigma</th></tr></thead>\n<tbody>\n');

        for r = 1:numel(idx)
            k = idx(r);
            imgPath = paths{k};
            if ~isempty(relPrefix)
                imgPath = fullfile(relPrefix, imgPath);
            end
            imgPath = strrep(imgPath, '\', '/');
            [~, name, ext] = fileparts(paths{k});
            itemName = [name ext];
            fprintf(fid, '<tr>');
            fprintf(fid, '<td>%d</td>', r);
            fprintf(fid, '<td><img src="%s" alt="%s"></td>', imgPath, itemName);
            fprintf(fid, '<td>%s</td>', itemName);
            fprintf(fid, '<td>%.4f</td>', muSorted(r));
            fprintf(fid, '<td>%.4f</td>', sigma(k));
            fprintf(fid, '</tr>\n');
        end

        fprintf(fid, '</tbody></table>\n');
    end

    fprintf(fid, '</body>\n</html>\n');
    fclose(fid);
end

function writeRankingPdf(resultsPhase1, pics, outputDir, rootDir)
    pdfPath = fullfile(outputDir, 'ranking.pdf');
    if exist(pdfPath, 'file')
        delete(pdfPath);
    end

    categories = fieldnames(pics);
    for c = 1:numel(categories)
        cat = categories{c};
        if ~isfield(resultsPhase1, 'modelFinal') || ~isfield(resultsPhase1.modelFinal, cat)
            continue;
        end

        model = resultsPhase1.modelFinal.(cat);
        mu = model.mu(:);
        sigma = model.sigma(:);
        paths = pics.(cat).paths;

        [muSorted, idx] = sort(mu, 'descend');
        nItems = numel(idx);

        figW = 900;
        figH = max(600, nItems * 140);
        fig = figure('Visible','off','Color','w','Position',[100 100 figW figH]);

        % Title at top
        annotation(fig, 'textbox', [0 0.96 1 0.04], ...
            'String', ['Phase 1 Ranking - ' cat], ...
            'EdgeColor', 'none', 'HorizontalAlignment', 'center', ...
            'FontWeight', 'bold', 'Interpreter', 'none');

        for r = 1:nItems
            k = idx(r);

            axImg = subplot(nItems, 2, (r - 1) * 2 + 1);
            imgPath = resolveImagePath(paths{k}, rootDir);
            if ~isempty(imgPath) && exist(imgPath, 'file') == 2
                try
                    img = imread(imgPath);
                    imshow(img, 'Parent', axImg);
                catch
                    axis(axImg, 'off');
                    text(0.5, 0.5, 'Image load error', 'Units', 'normalized', ...
                        'HorizontalAlignment', 'center', 'Parent', axImg);
                end
            else
                axis(axImg, 'off');
                text(0.5, 0.5, 'Image not found', 'Units', 'normalized', ...
                    'HorizontalAlignment', 'center', 'Parent', axImg);
            end
            axis(axImg, 'off');

            axTxt = subplot(nItems, 2, (r - 1) * 2 + 2);
            axis(axTxt, 'off');
            xlim(axTxt, [0 1]);
            ylim(axTxt, [0 1]);
            [~, name, ext] = fileparts(paths{k});
            itemName = [name ext];
            infoLine = sprintf('Rank %d\\nItem: %s\\nmu: %.4f\\nsigma: %.4f', ...
                r, itemName, muSorted(r), sigma(k));
            text(0.02, 0.5, infoLine, 'Units', 'normalized', ...
                'FontSize', 10, 'Interpreter', 'none', 'Parent', axTxt);
        end

        % Print/append PDF
        set(fig, 'PaperUnits', 'inches');
        paperW = 8.5;
        paperH = max(11, nItems * 1.4);
        set(fig, 'PaperSize', [paperW paperH]);
        set(fig, 'PaperPosition', [0 0 paperW paperH]);
        try
            if c == 1
                print(fig, pdfPath, '-dpdf');
            else
                print(fig, pdfPath, '-dpdf', '-append');
            end
        catch
            try
                if c == 1
                    exportgraphics(fig, pdfPath, 'ContentType', 'vector');
                else
                    exportgraphics(fig, pdfPath, 'Append', true, 'ContentType', 'vector');
                end
            catch
                warning('Could not write ranking.pdf for %s', cat);
            end
        end

        close(fig);
    end
end

function writeTrialsPdf(resultsPhase1, pics, muHistByCat, sigmaHistByCat, nTrials, outputDir, rootDir)
    pdfPath = fullfile(outputDir, 'trials.pdf');
    if exist(pdfPath, 'file')
        delete(pdfPath);
    end

    for t = 1:nTrials
        catStr = string(resultsPhase1.category(t));
        if strlength(catStr) == 0
            continue;
        end
        cat = char(catStr);
        if ~isfield(pics, cat) || ~isfield(muHistByCat, cat) || ~isfield(sigmaHistByCat, cat)
            continue;
        end

        iIdx = resultsPhase1.i(t);
        jIdx = resultsPhase1.j(t);
        winIdx = resultsPhase1.winner(t);
        loseIdx = iIdx + jIdx - winIdx;
        liking = resultsPhase1.liking(t);
        indecision = resultsPhase1.indecision(t);

        mu_hist = muHistByCat.(cat);
        sigma_hist = sigmaHistByCat.(cat);
        if t > size(mu_hist, 1)
            continue;
        end

        if t == 1
            mu_before = zeros(1, size(mu_hist, 2));
            sigma_before = getSigma0(resultsPhase1, cat) * ones(1, size(mu_hist, 2));
        else
            mu_before = mu_hist(t - 1, :);
            sigma_before = sigma_hist(t - 1, :);
        end
        mu_after = mu_hist(t, :);
        sigma_after = sigma_hist(t, :);

        fig = figure('Visible','off','Color','w','Position',[100 100 900 700]);
        tl = tiledlayout(fig, 2, 2, 'Padding', 'compact', 'TileSpacing', 'compact');

        titleText = sprintf('Trial %d / %d | Category: %s | Winner: %d | Loser: %d', ...
            t, nTrials, cat, winIdx, loseIdx);
        title(tl, titleText, 'Interpreter', 'none');

        % Left item image
        ax1 = nexttile(tl, 1);
        imgPath1 = resolveImagePath(pics.(cat).paths{iIdx}, rootDir);
        drawItemImage(ax1, imgPath1);
        title(ax1, sprintf('Item %d', iIdx), 'Interpreter', 'none');

        % Right item image
        ax2 = nexttile(tl, 2);
        imgPath2 = resolveImagePath(pics.(cat).paths{jIdx}, rootDir);
        drawItemImage(ax2, imgPath2);
        title(ax2, sprintf('Item %d', jIdx), 'Interpreter', 'none');

        % Left item text
        ax3 = nexttile(tl, 3);
        drawItemText(ax3, iIdx, winIdx, liking, ...
            mu_before(iIdx), mu_after(iIdx), sigma_before(iIdx), sigma_after(iIdx));

        % Right item text
        ax4 = nexttile(tl, 4);
        drawItemText(ax4, jIdx, winIdx, liking, ...
            mu_before(jIdx), mu_after(jIdx), sigma_before(jIdx), sigma_after(jIdx));

        % Add shared trial-level info
        annotation(fig, 'textbox', [0.02 0.02 0.96 0.06], ...
            'String', sprintf('Indecision: %.1f | Liking rating (chosen item): %.1f', indecision, liking), ...
            'EdgeColor', 'none', 'HorizontalAlignment', 'center', 'Interpreter', 'none');

        % Fit page to avoid "figure too large" warnings
        set(fig, 'PaperUnits', 'inches');
        set(fig, 'PaperSize', [8.5 11]);
        set(fig, 'PaperPosition', [0 0 8.5 11]);

        try
            if t == 1
                print(fig, pdfPath, '-dpdf', '-bestfit');
            else
                print(fig, pdfPath, '-dpdf', '-bestfit', '-append');
            end
        catch
            try
                if t == 1
                    exportgraphics(fig, pdfPath, 'ContentType', 'vector');
                else
                    exportgraphics(fig, pdfPath, 'Append', true, 'ContentType', 'vector');
                end
            catch
                warning('Could not write trials.pdf for trial %d', t);
            end
        end

        close(fig);
    end
end

function saveMuHistoryPlot(muHistByCat, outputDir)
    cats = fieldnames(muHistByCat);
    if isempty(cats)
        return;
    end

    fig = figure('Visible','off','Color','w','Position',[100 100 900 700]);

    for c = 1:numel(cats)
        cat = cats{c};
        mu_hist = muHistByCat.(cat);

        subplot(numel(cats), 1, c);
        imagesc(mu_hist);
        set(gca, 'YDir', 'normal');
        xlabel('Item');
        ylabel('Trial');
        title([cat ' mu history']);
        colorbar;
    end

    saveas(fig, fullfile(outputDir, 'mu_hist.png'));
    close(fig);
end

function sigma0 = getSigma0(resultsPhase1, cat)
    sigma0 = 1.0;
    if isfield(resultsPhase1, 'modelFinal') && isfield(resultsPhase1.modelFinal, cat)
        model = resultsPhase1.modelFinal.(cat);
        if isfield(model, 'hyper') && isfield(model.hyper, 'sigma0')
            sigma0 = model.hyper.sigma0;
        end
    end
end

function relPrefix = computeRelativePrefix(outputDir, rootDir)
    relPrefix = '';
    if nargin < 2 || isempty(rootDir)
        return;
    end

    if startsWith(outputDir, rootDir, 'IgnoreCase', true)
        relSub = outputDir(length(rootDir) + 1:end);
        if startsWith(relSub, filesep)
            relSub = relSub(2:end);
        end
        if isempty(relSub)
            relPrefix = '';
            return;
        end

        parts = strsplit(relSub, filesep);
        parts = parts(~cellfun('isempty', parts));
        relPrefix = strjoin(repmat("..", 1, numel(parts)), filesep);
    end
end

function imgPath = resolveImagePath(relPath, rootDir)
    imgPath = relPath;
    if exist(imgPath, 'file') == 2
        return;
    end
    if nargin >= 2 && ~isempty(rootDir)
        altPath = fullfile(rootDir, relPath);
        if exist(altPath, 'file') == 2
            imgPath = altPath;
            return;
        end
    end
end

function drawItemImage(ax, imgPath)
    axis(ax, 'off');
    if ~isempty(imgPath) && exist(imgPath, 'file') == 2
        try
            img = imread(imgPath);
            imshow(img, 'Parent', ax);
        catch
            text(0.5, 0.5, 'Image load error', 'Units', 'normalized', ...
                'HorizontalAlignment', 'center', 'Parent', ax);
        end
    else
        text(0.5, 0.5, 'Image not found', 'Units', 'normalized', ...
            'HorizontalAlignment', 'center', 'Parent', ax);
    end
end

function drawItemText(ax, itemIdx, winIdx, liking, muBefore, muAfter, sigmaBefore, sigmaAfter)
    axis(ax, 'off');
    xlim(ax, [0 1]);
    ylim(ax, [0 1]);

    if itemIdx == winIdx
        likingLine = sprintf('Liking (chosen): %.1f', liking);
        winnerLine = 'Winner: yes';
    else
        likingLine = 'Liking (chosen): n/a';
        winnerLine = 'Winner: no';
    end

    deltaMu = muAfter - muBefore;
    deltaSigma = sigmaAfter - sigmaBefore;
    infoLine = sprintf(['Item %d\\n%s\\n%s\\n' ...
        'mu: %.4f -> %.4f (Δ %.4f)\\n' ...
        'sigma: %.4f -> %.4f (Δ %.4f)'], ...
        itemIdx, winnerLine, likingLine, ...
        muBefore, muAfter, deltaMu, ...
        sigmaBefore, sigmaAfter, deltaSigma);

    text(0.02, 0.95, infoLine, 'Units', 'normalized', ...
        'VerticalAlignment', 'top', 'FontSize', 10, 'Interpreter', 'none', 'Parent', ax);
end

function out = sanitizeIdLocal(val)
    if isstring(val)
        val = char(val);
    end
    if ~ischar(val)
        val = char(string(val));
    end
    out = regexprep(strtrim(val), '[^A-Za-z0-9_-]', '_');
    if isempty(out)
        out = 'anon';
    end
end
