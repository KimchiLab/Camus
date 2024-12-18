% ExportIll.m
% Eyal Kimchi, uploaded 2019
% Function to try to streamline export of Matlab figures to Illustrator (not perfect)
% Saves an .ps postscript file/vector art for opening in illustrator
% Also exports .png files for preview.
% And .pdf file in newer versions of Matlab: seem to work better than older versions
%
% More info:
% http://neuropsyence.blogspot.com/2007/12/making-figures-matlab-to-illustrator.html
%
% Some prior references: (some no longer active)
% https://www.mathworks.com/matlabcentral/fileexchange/23629-export_fig
% https://www.mathworks.com/matlabcentral/fileexchange/7401-scalable-vector-graphics-svg-export-of-figures
% http://www.mathworks.com/support/solutions/data/1-1B33H.html?solution=1-1B33H
% http://www.mathworks.com/support/solutions/data/1-19LQF.html?solution=1-19LQF
% http://www.sccn.ucsd.edu/eeglab/printfig.html

function ExportPicFullOrient(save_name, paper_orient, paper_size, str_res, flag_pdf)

% get(gcf, 'PaperOrientation')

if ~exist('flag_pdf', 'var')
    flag_pdf = true;
end

if nargin < 2 
    paper_orient = 'l';
end

if nargin < 3
    if lower(paper_orient) == 'l'
        paper_size = [11 8.5];
    else
        paper_size = [8.5 11];
    end
end

if lower(paper_orient) == 'l'
    if paper_size(2) > paper_size(1)
        paper_size = paper_size(end:-1:1);
    end
    set(gcf, 'PaperPosition', [.25 .25 paper_size - 0.5]);
    orient(gcf,'landscape');
else
    if paper_size(1) > paper_size(2)
        paper_size = paper_size(end:-1:1);
    end
    set(gcf, 'PaperPosition', [0.25 0.25, paper_size - 0.5]);
    orient(gcf,'portrait');
    %     orient(gcf,'tall');
end

set(gcf, 'PaperUnits', 'inches');
set(gcf, 'PaperSize', paper_size);

if nargin < 1 || isempty(save_name)
    % If no save_name is passed in, then use a temporary directory/file
    % This may cause an error if it does not exist
    if exist('C:\temp', 'dir')
        save_name = 'C:\temp\temp';
    else
        fprintf('Please input a save file name or change default save dir in code\n');
        return;
    end
end

if ~exist('str_res', 'var')
    str_res= '-r150';
end


warning('off', 'MATLAB:print:DeprecatedOptionAdobecset');
if flag_pdf
    % Some features below only work in earlier versions of Matlab
    [str_ver, str_date] = version;
    vec_date = datevec(str_date);
    if vec_date(1) <= 2013
        print('-dpsc2', '-noui', '-adobecset', '-painters', [save_name '.ps']);
    elseif vec_date(1) <= 2016
        %     set(gcf, 'PaperOrientation', 'landscape');
        print('-dpsc2', '-noui', '-painters', [save_name '.ps']);
    else
        %     set(gcf,'PaperPositionMode','manual'); % Better for R2017a+?
        %     orient(gcf,'landscape'); % works better in R2017a than properties above
        %     print('-dpsc2', '-noui', '-painters', '-fillpage', [save_name '.ps']); % "Restores" maximized window in R2018a
        print('-dpdf', '-noui', '-painters', '-fillpage', [save_name '.pdf']);
    end
end

% get(gcf, 'PaperOrientation')

print('-dpng', '-noui', '-painters', str_res, [save_name '.png']);
% print('-dsvg', '-noui', '-painters', [save_name '.svg']);

% If no filename was given, then "run" the temp file: will open whatever program is associated with ps files
if nargin < 1 || strcmp(save_name(end-3:end), 'temp')
    eval(['!' save_name '.png']);
end

