% Returns a table of all sessions (tbl_session) and the subset that match the requested conditions (tbl_sub)
function [tbl_sub, tbl_session] = CamusIdentifySessions(dir_spreadsheet, ...
    name_substance, name_lightdark, name_mouse, name_sex, ...
    name_genotype, age_limit_mo, dose_limit_mg_kg, name_strain)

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
if ~exist('name_strain', 'var')
    name_strain = {};
end

%% Load session data
warning('off', 'MATLAB:table:ModifiedAndSavedVarnames');
file_spreadsheet = 'CamusSessions_Natalia.xlsx';
opts = detectImportOptions(fullfile(dir_spreadsheet, file_spreadsheet), 'Sheet', 'Sessions');
opts = setvartype(opts, "MouseID", "char");
opts = setvartype(opts, "Age_moEst_", "double");
opts = setvartype(opts, "DateSession", "datetime");
opts = setvaropts(opts, 'DateSession', 'InputFormat', 'yyyy/MM/dd');
opts = setvartype(opts, "Time", "datetime");
opts = setvaropts(opts, 'Time', 'InputFormat', 'HH:mm');
tbl_session = readtable(fullfile(dir_spreadsheet, file_spreadsheet), opts, 'Sheet', 'Sessions');
tbl_session.dts_session = tbl_session.DateSession + timeofday(tbl_session.Time);
tbl_session.dts_session.Format = 'yyyy/MM/dd HH:mm';
warning('on', 'MATLAB:table:ModifiedAndSavedVarnames');

%% Find relevant sessions
mask_include = true(size(tbl_session, 1), 1);
if isnumeric(tbl_session.Problem)
    mask_include = mask_include & tbl_session.Problem ~= 1;
end
mask_include = mask_include & cellfun(@numel, tbl_session.MouseID);
if exist('name_lightdark', 'var') && numel(name_lightdark)
    mask_include = mask_include & startsWith(tbl_session.LightDark, name_lightdark, 'IgnoreCase', true);
end
if exist('name_substance', 'var') && numel(name_substance)
    mask_include = mask_include & startsWith(tbl_session.Substance, name_substance, 'IgnoreCase', true);
end
if exist('name_mouse', 'var') && numel(name_mouse)
    mask_include = mask_include & startsWith(tbl_session.MouseID, name_mouse, 'IgnoreCase', true);
end
if exist('name_sex', 'var') && numel(name_sex)
    mask_include = mask_include & startsWith(tbl_session.Sex, name_sex, 'IgnoreCase', true);
end
if exist('name_genotype', 'var') && numel(name_genotype)
    mask_include = mask_include & startsWith(tbl_session.Genotype, name_genotype, 'IgnoreCase', true);
end
if exist('name_strain', 'var') && numel(name_strain)
    mask_include = mask_include & startsWith(tbl_session.Strain, name_strain, 'IgnoreCase', true);
end
mask_include = mask_include & (age_limit_mo(1) <= tbl_session.Age_moEst_ & tbl_session.Age_moEst_ <= age_limit_mo(2));
mask_include = mask_include & (dose_limit_mg_kg (1) <= tbl_session.Dose_mg_kg_ & tbl_session.Dose_mg_kg_ <= dose_limit_mg_kg (2));
tbl_sub = tbl_session(mask_include, :);

%% Sort rows
tbl_sub = sortrows(tbl_sub, {'MouseID', 'Substance', 'DateSession'});