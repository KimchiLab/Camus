%% Script: Build long LME table across plans and features, write single CSV
% Requirements: CamusDir.m, CamusSessionsPlotResults.m, PlannedCamusAnalyses_EK.xlsx
% Output: CSV for R mixed models with provenance columns

%% Paths
cd(fileparts(matlab.desktop.editor.getActiveFilename)); % Script directory
camus_dir = CamusDir();

%% Load log and DB
file_log = 'CamusSessionsDbBinFeaturesLog.csv';
fullfile_log = fullfile(camus_dir.summary, file_log);
if exist(fullfile_log, 'file')
    opts = detectImportOptions(fullfile_log);
    opts.VariableTypes = repmat({'char'}, 1, size(opts.VariableTypes, 2));
    tbl_log = readtable(fullfile_log, opts);
else
    error('Log file not found: %s', fullfile_log);
end

% Choose DB to load (default: last in log)
filename_load = tbl_log.Filename{end};
fprintf('Loading %s from %s ...\n', filename_load, camus_dir.summary);
load(fullfile(camus_dir.summary, filename_load));  % loads tbl_sub, dur_bin, hour_limit, etc.

%% Validate and clean sessions
mask_invalid = cellfun(@numel, tbl_sub.bin_dts_frame) == 0;
idx_notes = find(strcmpi('Notes', tbl_sub.Properties.VariableNames));
if isempty(idx_notes), idx_notes = size(tbl_sub,2); end

if any(mask_invalid)
    fprintf('%d sessions removed: no frame timestamps\n', sum(mask_invalid));
    tbl_remove = tbl_sub(mask_invalid, :);
    tbl_sub(mask_invalid, :) = [];
    if ~isempty(tbl_remove), disp(sortrows(tbl_remove(:, 1:idx_notes), {'DateSession','Cage','MouseID'})); end
end

% Mouse tracking completeness
thresh_mouse = 0.9;
mean_nan = mean(isnan(vertcat(tbl_sub.bin_MouseCenter_x{:})), 2);
mask_invalid = mean_nan > thresh_mouse;
if any(mask_invalid)
    fprintf('%d sessions removed: mouse absent > %.2f of time\n', sum(mask_invalid), thresh_mouse);
    tbl_remove = tbl_sub(mask_invalid, :);
    tbl_sub(mask_invalid, :) = [];
    if ~isempty(tbl_remove), disp(sortrows(tbl_remove(:, 1:idx_notes), {'DateSession','Cage','MouseID'})); end
end

%% Age bins
tbl_sub.AgeRound = round(tbl_sub.Age_moEst_);
[cat_count, cat_edge, cat_temp] = histcounts(tbl_sub.Age_moEst_, [0, 6, 12, 18, 24]);
tbl_sub.AgeBin = repmat("", size(tbl_sub, 1), 1);
for i_cat = 1:numel(cat_count)
    tbl_sub.AgeBin(cat_temp == i_cat) = {sprintf('%2d-%2dmo', cat_edge(i_cat), cat_edge(i_cat+1))};
end

%% Dose text column
str_dose = StringFromVariousDataTypes(tbl_sub.Dose_mg_kg_);
tbl_sub.DoseText = mat2cell(str_dose, ones(size(tbl_sub, 1), 1), size(str_dose, 2));

%% Working copy and basic exclusions (Script 2 behavior)
tbl_db = tbl_sub;
cell_target = {'?', 'Surgery', 'EEG', 'BupER'};
for i_target = 1:numel(cell_target)
    str_target = cell_target{i_target};
    mask_bad = contains(tbl_db.Substance, str_target, 'IgnoreCase', true);
    if any(mask_bad)
        fprintf('%d sessions removed: Substance contains "%s"\n', sum(mask_bad), str_target);
        tbl_remove = tbl_db(mask_bad, :);
        tbl_db(mask_bad, :) = [];
        if ~isempty(tbl_remove), disp(sortrows(tbl_remove(:, 1:idx_notes), {'DateSession','Cage','MouseID'})); end
    end
end

%% Abbreviations (for labels/filenames)
tbl_db.SubAbbrev = string(tbl_db.Substance);   % ensure string type
tbl_db.SubAbbrev = replace(tbl_db.SubAbbrev, "cfos", "");  % remove tokens
for tok = {'LPS','Scop','Sal','Poly I:C','cfosLPS','cfosSal'}
    mask = startsWith(tbl_db.SubAbbrev, tok{1}, 'IgnoreCase', true);
    tbl_db.SubAbbrev(mask) = tok{1};
end

%% Features to include in the LME (can be multiple)
col_bin_data = {
    'bin_Velocity'
    'bin_NestLikelihood'
};
% Can add any features 

%% Define bin duration of interest % Reformat bins if needed: 
% Only applies if nothing specified in PlannedAnalysis spreadsheet

% dur_bin_new = dur_bin; 
% dur_bin_new = minutes(1); % To rebin 
% dur_bin_new = minutes(10); % To rebin 
dur_bin_new = minutes(30); % To rebin 
% dur_bin_new = hours(1); % To rebin 
% dur_bin_new = hours(2); % To rebin 
% dur_bin_new = hours(4); % To rebin 
% dur_bin_new = hours(6); % To rebin

%% Load planned analyses
file_plan_xls = 'PlannedCamusAnalyses_EK.xlsx';
tbl_plan = readtable(fullfile(camus_dir.analysis, file_plan_xls));
if any(strcmpi('FlagSkip', tbl_plan.Properties.VariableNames))
    tbl_plan = tbl_plan(tbl_plan.FlagSkip ~= 1, :);
end

%% Accumulators for the grand LME table and filename meta
tbl_lme_all = table();
hour_pairs = [];        % store [start end] per plan for filename tag
bin_minutes = [];       % store per-plan bin minutes for filename tag
feature_names_seen = string.empty(0,1);

%% Helper: sanitize short tag for filenames
sanitizeTag = @(s) regexprep(char(s), '[^A-Za-z0-9\+\-_=]', '');

%% Iterate over planned analyses
for i_plan = 1:size(tbl_plan, 1)
    % ----- Restriction parsing: support =, <=, >= (Script 2 style) -----
    str_restrict = tbl_plan.RestrictCriteria{i_plan};
    idx_equal       = find(str_restrict == '=');
    idx_lessthan    = find(str_restrict == '<');
    idx_greaterthan = find(str_restrict == '>');
    idx_compare     = sort([idx_equal, idx_lessthan, idx_greaterthan]);
    idx_semicolon   = find(str_restrict == ';');
    if numel(idx_semicolon) < numel(idx_compare), idx_semicolon(end+1) = numel(str_restrict)+1; end
    idx_semicolon = [0, idx_semicolon];

    mask = true(size(tbl_db, 1), 1);
    fprintf('\nPlan %d/%d\n', i_plan, size(tbl_plan, 1));
    fprintf('Pre-restrict: %d sessions\n', sum(mask));

    for i_crit = 1:numel(idx_compare)
        restrict_field = strtrim(str_restrict(idx_semicolon(i_crit)+1 : idx_compare(i_crit)-1));
        if any(idx_lessthan == idx_compare(i_crit))
            compare = '<';
        elseif any(idx_greaterthan == idx_compare(i_crit))
            compare = '>';
        else
            compare = '=';
        end
        str_value = str_restrict(idx_compare(i_crit)+1 : idx_semicolon(i_crit+1)-1);
        idx_comma = find(str_value == ',');
        if isempty(idx_comma) || idx_comma(end) < numel(str_value), idx_comma(end+1) = numel(str_value)+1; end
        idx_comma = [0, idx_comma];

        mask_field = false(size(tbl_db, 1), 1);
        for i_val = 1:numel(idx_comma)-1
            restrict_value = strtrim(str_value(idx_comma(i_val)+1 : idx_comma(i_val+1)-1));
            if isnumeric(tbl_db.(restrict_field))
                switch compare
                    case '<',  mask_tmp = tbl_db.(restrict_field) <= str2double(restrict_value);
                    case '>',  mask_tmp = tbl_db.(restrict_field) >= str2double(restrict_value);
                    otherwise, mask_tmp = tbl_db.(restrict_field) == str2double(restrict_value);
                end
            else
                mask_tmp = startsWith(tbl_db.(restrict_field), restrict_value);
            end
            fprintf('Restrict Field=%s, %c %s: %d sessions\n', restrict_field, compare, restrict_value, sum(mask_tmp));
            mask_field = mask_field | mask_tmp;
        end
        mask = mask & mask_field;
    end

    fprintf('Post-restrict: %d sessions\n', sum(mask));
    tbl_restrict = tbl_db(mask, :);
    if isempty(tbl_restrict)
        fprintf('Skipping plan %d: no sessions.\n', i_plan);
        continue;
    end

    % ----- Grouping fields for plotting -----
    str_analyze = tbl_plan.AnalyzeField{i_plan};
    if ~isempty(str_analyze)
        idx_comma = find(str_analyze == ',');
        if isempty(idx_comma) || idx_comma(end) < numel(str_analyze), idx_comma(end+1) = numel(str_analyze)+1; end
        idx_comma = [0, idx_comma];
        field_group = cell(numel(idx_comma)-1, 1);
        for ii = 1:numel(idx_comma)-1
            field_group{ii} = strtrim(str_analyze(idx_comma(ii)+1 : idx_comma(ii+1)-1));
        end
        fprintf('Field Analyze: %s\n', field_group{:});
    else
        field_group = {};
    end

    % ----- Hour limit overrides -----
    if ~ismissing(tbl_plan.HourLimit(i_plan))
        tmp = regexp(tbl_plan.HourLimit{i_plan}, '([-\d]*),([-\d]*)', 'tokens');
        hour_plot = [str2double(tmp{1}{1}), str2double(tmp{1}{2})];
    else
        hour_plot = hour_limit; % from DB
    end

    % ----- Rebin override -----
    if any(strcmpi('DurBinNewMin', tbl_plan.Properties.VariableNames)) && ~ismissing(tbl_plan.DurBinNewMin(i_plan))
        dur_bin_new = minutes(tbl_plan.DurBinNewMin(i_plan));
    end
    this_bin_min = minutes(dur_bin_new);
    bin_minutes(end+1,1) = this_bin_min;

    % ----- Optional colors per plan -----
    if any(strcmpi('Colors', tbl_plan.Properties.VariableNames)) && ~ismissing(tbl_plan.Colors(i_plan))
        colors = split(tbl_plan.Colors{i_plan}, ';');
    else
        colors = [];
    end

    % ----- Iterate features for this plan -----
    features_for_lme = col_bin_data;
    for i_feat = 1:numel(features_for_lme)
        this_feat = features_for_lme{i_feat};
        feature_names_seen(end+1,1) = string(regexprep(this_feat, '^bin_', ''));

        % Title for plot function (helps provenance if saved)
        str_title = sprintf('Restrict:%s; Group:%s; Time:%02dto%02dhr; Feat:%s', ...
            tbl_plan.RestrictCriteria{i_plan}, tbl_plan.AnalyzeField{i_plan}, ...
            hour_plot(1), hour_plot(2), this_feat);

        % Call aggregator/plotter (returns data & x_coords)
        [h_fig, data, x_coords] = CamusSessionsPlotResults( ...
            tbl_restrict, field_group, hour_plot, dur_bin, dur_bin_new, ...
            str_title, {this_feat}, colors);

        % ---- Expand to tall rows for LME ----
        if ~isempty(data) && ~isempty(x_coords)
            % Harmonize shapes
            [nMouse_data, nBins_data] = size(data);
            nMouse_tbl = height(tbl_restrict);
            nBins_x    = numel(x_coords);
            if nMouse_data ~= nMouse_tbl
                warning('LME:MouseCountMismatch', ...
                    'data rows (%d) ≠ tbl_restrict rows (%d). Trimming to min.', ...
                    nMouse_data, nMouse_tbl);
            end
            if nBins_data ~= nBins_x
                warning('LME:BinCountMismatch', ...
                    'data columns (%d) ≠ numel(x_coords) (%d). Trimming to min.', ...
                    nBins_data, nBins_x);
            end
            nMouse = min(nMouse_data, nMouse_tbl);
            nBins  = min(nBins_data, nBins_x);
            data     = data(1:nMouse, 1:nBins);
            x_coords = x_coords(1:nBins);

            % Indices (for per-mouse covariates)
            [mouseIdx, ~] = ndgrid(1:nMouse, 1:nBins);
            mouseIdx = mouseIdx(:);
            
            % Build tall table
            tbl_this = table;
            
            % Response
            tbl_this.Value   = data(:);
            
            % Mouse-level covariates (guarded)
            tbl_this.MouseID = tbl_restrict.MouseID(mouseIdx);
            if ismember('Sex',       tbl_restrict.Properties.VariableNames), tbl_this.Sex       = tbl_restrict.Sex(mouseIdx); end
            if ismember('Genotype',  tbl_restrict.Properties.VariableNames), tbl_this.Genotype  = tbl_restrict.Genotype(mouseIdx); end
            if ismember('Substance', tbl_restrict.Properties.VariableNames), tbl_this.Substance = tbl_restrict.Substance(mouseIdx); end
            if ismember('AgeBin',    tbl_restrict.Properties.VariableNames), tbl_this.AgeBin    = tbl_restrict.AgeBin(mouseIdx); end
            
            % Time covariates (robust: repeat each bin center for all mice)
            x_coords = x_coords(:);                         % ensure column vector
            durationTall = repmat(x_coords, nMouse, 1);     % length = nMouse * nBins
            tbl_this.Duration = durationTall;
            tbl_this.Day      = ceil(days(tbl_this.Duration));
            tbl_this.DurMod   = mod(tbl_this.Duration, hours(24));
            
            % Light/Dark
            lightsOff = [9 21];
            hmod = hours(tbl_this.DurMod);
            tbl_this.LightDark = repmat("Light", height(tbl_this), 1);
            tbl_this.LightDark(hmod >= lightsOff(1) & hmod < lightsOff(2)) = "Dark";
            
            % Provenance
            tbl_this.Feature          = repmat(string(this_feat), height(tbl_this), 1);
            tbl_this.PlanIdx          = repmat(i_plan,            height(tbl_this), 1);
            tbl_this.RestrictCriteria = repmat(string(tbl_plan.RestrictCriteria{i_plan}), height(tbl_this), 1);
            tbl_this.AnalyzeField     = repmat(string(tbl_plan.AnalyzeField{i_plan}),     height(tbl_this), 1);
            tbl_this.HourStart        = repmat(hour_plot(1), height(tbl_this), 1);
            tbl_this.HourEnd          = repmat(hour_plot(2), height(tbl_this), 1);
            tbl_this.DurBinMin        = repmat(this_bin_min, height(tbl_this), 1);
            
            % Append
            tbl_lme_all = [tbl_lme_all; tbl_this];

        end
    end % <-- end features loop

    % record hour range once per plan (was previously inside feature loop)
    hour_pairs(end+1, :) = hour_plot;
end % <-- end plans loop  [this was the missing END]

%% Finalize LME table
if isempty(tbl_lme_all)
    warning('No LME rows accumulated. No file written.');
    return;
end

% Drop NaN responses
tbl_lme_all = tbl_lme_all(~isnan(tbl_lme_all.Value), :);

% Categorical factors (nice for R)
for f = {'MouseID','Sex','Genotype','Substance','AgeBin','LightDark','AnalyzeField','Feature'}
    if ismember(f{1}, tbl_lme_all.Properties.VariableNames)
        tbl_lme_all.(f{1}) = categorical(tbl_lme_all.(f{1}));
    end
end

%% Filename strategy for multi-plan, multi-feature
ts = datestr(now, 'yyyymmdd-HHMMSS');
nPlans = numel(unique(tbl_lme_all.PlanIdx));

% Feature tag
feat_short = unique(string(regexprep(feature_names_seen, '^bin_', '')), 'stable');
if numel(feat_short) == 0
    featTag = 'NA';
elseif numel(feat_short) <= 3
    featTag = strjoin(feat_short, '+');
else
    featTag = sprintf('%s+%s+%s+More', feat_short(1), feat_short(2), feat_short(3));
end
if strlength(featTag) > 30, featTag = extractBefore(featTag, 31); end
featTag = sanitizeTag(featTag);

% Hour tag
if size(hour_pairs,1) >= 1
    hour_unique = unique(hour_pairs, 'rows');
    if size(hour_unique,1) == 1
        hourTag = sprintf('%dto%d', hour_unique(1), hour_unique(2));
    else
        hourTag = 'Multi';
    end
else
    hourTag = 'NA';
end
hourTag = sanitizeTag(hourTag);

% Bin tag
if ~isempty(bin_minutes)
    bin_unique = unique(bin_minutes);
    if numel(bin_unique) == 1
        binTag = sprintf('%dmin', bin_unique);
    else
        binTag = 'Multi';
    end
else
    binTag = 'NA';
end
binTag = sanitizeTag(binTag);

% Assemble filename
out_name = sprintf('LME_%s_P%d_F%s_H%s_B%s.csv', ts, nPlans, featTag, hourTag, binTag);
out_path = fullfile(camus_dir.analysis, out_name);

%% Write
writetable(tbl_lme_all, out_path);
fprintf('Wrote LME table (%d rows) to:\n%s\n', height(tbl_lme_all), out_path);


