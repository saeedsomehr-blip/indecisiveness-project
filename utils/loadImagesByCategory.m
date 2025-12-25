function pics = loadImagesByCategory()
    categories = {'backpack','notebook'};
    pics = struct();

    utilsDir = fileparts(mfilename('fullpath'));
    projectRoot = fileparts(utilsDir);

    for c = 1:length(categories)
        cat = categories{c};
        folder = fullfile(projectRoot, 'pics', cat);
        files = dir(fullfile(folder,'*.jpg'));
        [~, idx] = sort({files.name});
        files = files(idx);

        n = length(files);
        pics.(cat).paths = cell(n,1);
        for i = 1:n
            pics.(cat).paths{i} = fullfile(folder, files(i).name);
        end
    end
end
