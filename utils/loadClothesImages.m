function imgPaths = loadClothesImages()
% loadClothesImages  Return ordered image paths from pics/clothes.
    utilsDir = fileparts(mfilename('fullpath'));
    projectRoot = fileparts(utilsDir);
    folder = fullfile(projectRoot, 'pics', 'clothes');
    files = dir(fullfile(folder, '*.jpg'));
    if isempty(files)
        error('No clothes images found in %s.', folder);
    end

    [~, idx] = sort({files.name});
    files = files(idx);

    n = numel(files);
    imgPaths = cell(n, 1);
    for i = 1:n
        imgPaths{i} = fullfile(folder, files(i).name);
    end
end
