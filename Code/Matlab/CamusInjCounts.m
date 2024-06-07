%% PATHs: Go to script/code folder (vs temporarily add to path)
cd(fileparts(matlab.desktop.editor.getActiveFilename)); % Go to script directory/folder
camus_dir = CamusDir();

%% Identify sessionections done or planned
tbl_session = CamusIdentifySession(camus_dir.spreadsheet);

%% Add Age categories
tbl_session.AgeRound = round(tbl_session.Age_moEst_);
[cat_count, cat_edge, cat_temp] = histcounts(tbl_session.Age_moEst_, [0, 5, 8, 24]);
for i_cat = 1:numel(cat_count)
    tbl_session.AgeCat(cat_temp == i_cat) = {sprintf('%d-%dmo', cat_edge(i_cat), cat_edge(i_cat+1))};
end

%% Summarize counts for various session types/ways of splitting data
col_cat = {'Substance', 'Dose_mg_kg_', 'LightDark', 'Genotype', 'AgeCat', 'Sex'};

for i_col = 1:numel(col_cat)
    [tbl_unique, ~, hash_tbl] = unique(tbl_session(:, col_cat(1:i_col)));
    tbl_unique.Count = nan(size(tbl_unique, 1), 1);
    for i_unique = 1:size(tbl_unique, 1)
        tbl_unique.Count(i_unique) = sum(hash_tbl == i_unique);
    end
    tbl_unique
end

