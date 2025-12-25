function model = initMultiCategoryModel(categories, nItems)
% initMultiCategoryModel
% ------------------------------------------------------------------
% Builds a separate preference model for each category.
%
% Inputs:
%   categories : cell array of category names, e.g. {'backpack','notebook'}
%   nItems     : number of items per category
%
% Output:
%   model      : struct with one field per category:
%                model.backpack, model.notebook, ...
% ------------------------------------------------------------------

    model = struct();

    for c = 1:length(categories)
        catName = categories{c};
        m = initPreferenceModel(nItems);

        % >>> add this block <<<
        if exist('initTransitiveGraph','file') == 2
            m.graph = initTransitiveGraph(nItems);
        end
        % <<< end new block <<<

        model.(catName) = m;
    end
end
