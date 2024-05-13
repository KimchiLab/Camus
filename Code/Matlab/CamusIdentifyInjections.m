% Returns a table of all injections (tbl_inj) and the subset that match the requested conditions (tbl_sub)
function [tbl_sub, tbl_inj] = CamusIdentifyInjections(dir_spreadsheet, name_substance, name_lightdark, name_mouse, name_sex, name_genotype, age_limit_mo, dose_limit_mg_kg)

%% Default values
if ~exist('dir_spreadsheet', 'var')
    camus_dir = CamusDir();
    dir_spreadsheet = camus_dir.spreadsheet;
end
if ~exist('name_substance', 'var')
    name_substance = {};
    % name_substance = {'Sal', 'Scop', 'LPS'};
end
if ~exist('name_lightdark', 'var')
    name_lightdark = {};
    % name_lightdark = {'Dark'};
end
if ~exist('name_mouse', 'var')
    name_mouse = {};
end
if ~exist('name_sex', 'var')
    name_sex = {};
end
if ~exist('name_genotype', 'var')
    name_genotype = {};
end
if ~exist('age_limit_mo', 'var') || isempty(age_limit_mo)
    age_limit_mo = [-inf inf];
end
if ~exist('dose_limit_mg_kg ', 'var') || isempty(dose_limit_mg_kg )
    dose_limit_mg_kg  = [-inf inf];
end

%% Load injection data
warning('off', 'MATLAB:table:ModifiedAndSavedVarnames');
% file_spreadsheet = 'MouseColony.xlsx';
file_spreadsheet = 'CamusInjections.xlsx';
opts = detectImportOptions(fullfile(dir_spreadsheet, file_spreadsheet), 'Sheet', 'Injections');
opts = setvartype(opts, "MouseID", "char");
opts = setvartype(opts, "DateInj", "datetime");
opts = setvaropts(opts, 'DateInj', 'InputFormat', 'yyyy/MM/dd');
opts = setvartype(opts, "Time", "datetime");
opts = setvaropts(opts, 'Time', 'InputFormat', 'HH:mm');
tbl_inj = readtable(fullfile(dir_spreadsheet, file_spreadsheet), opts, 'Sheet', 'Injections');
tbl_inj.dts_inj = tbl_inj.DateInj + timeofday(tbl_inj.Time);
tbl_inj.dts_inj.Format = 'yyyy/MM/dd HH:mm';
warning('on', 'MATLAB:table:ModifiedAndSavedVarnames');

%% Find relevant injections
mask_include = true(size(tbl_inj, 1), 1);
mask_include = mask_include & tbl_inj.Problem ~= 1;
mask_include = mask_include & cellfun(@numel, tbl_inj.MouseID);
if exist('name_lightdark', 'var') && numel(name_lightdark)
    mask_include = mask_include & startsWith(tbl_inj.LightDark, name_lightdark, 'IgnoreCase', true);
end
if exist('name_substance', 'var') && numel(name_substance)
    mask_include = mask_include & startsWith(tbl_inj.Substance, name_substance, 'IgnoreCase', true);
end
if exist('name_mouse', 'var') && numel(name_mouse)
    mask_include = mask_include & startsWith(tbl_inj.MouseID, name_mouse, 'IgnoreCase', true);
end
if exist('name_sex', 'var') && numel(name_sex)
    mask_include = mask_include & startsWith(tbl_inj.Sex, name_sex, 'IgnoreCase', true);
end
if exist('name_genotype', 'var') && numel(name_genotype)
    mask_include = mask_include & startsWith(tbl_inj.Genotype, name_genotype, 'IgnoreCase', true);
end
mask_include = mask_include & (age_limit_mo(1) <= tbl_inj.Age_moEst_ & tbl_inj.Age_moEst_ <= age_limit_mo(2));
mask_include = mask_include & (dose_limit_mg_kg (1) <= tbl_inj.Dose_mg_kg_ & tbl_inj.Dose_mg_kg_ <= dose_limit_mg_kg (2));
tbl_sub = tbl_inj(mask_include, :);

%% Sort rows
tbl_sub = sortrows(tbl_sub, {'MouseID', 'Substance', 'DateInj'});
