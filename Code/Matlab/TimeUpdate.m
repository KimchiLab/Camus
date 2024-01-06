classdef TimeUpdate
    properties
        i_step
        num_steps
        mod_step
        time_start
        time_current
        time_elapsed
        time_last_update
        str_text
    end

    methods
        function obj = TimeUpdate(input_arg)
            obj.time_start = tic();
        end

        function obj = Update(obj, input_arg)
            obj.time_current = tic();
            obj.time_elapsed = obj.time_current - obj.time_start;
        end
    end

%     events
%     end
% 
%     enumeration
%     end

end


% 
% 
% function dur_sec = TimeUpdate(i_step, num_steps, mod_step, timerVal, str_text)
% 
% if nargin < 5
%     str_text = '';
%     if nargin < 4
%         timerVal = [];
%         if nargin < 1
%             i_step = 1;
%             num_steps = 1;
%         end
%     end
% end
% if nargin < 3 || isempty(mod_step)
%     mod_step = 1;
% end
% 
% %% Code
% if 0 == mod(i_step, mod_step) || i_step == num_steps
%     
%     if isempty(timerVal)
%         dur = toc;
%     else
%         dur = toc(timerVal);
%     end
%     
%     dur_sec = seconds(dur);
%     dur_step = dur_sec / i_step;
%     est_dur = dur_step * num_steps;
%     est_left = est_dur - dur_sec;
% 
%     % Duration estimated as seconds, if too large, then convert to minutes, etc...
%     
%     if dur_sec > days(2)
%         dur_sec = days(days(dur_sec));
%         time_unit_dur = 'days';
%     elseif dur_sec > hours(2)
%         dur_sec = hours(hours(dur_sec));
%         time_unit_dur = 'hours';
%     elseif dur_sec > minutes(2)
%         dur_sec = minutes(minutes(dur_sec));
%         time_unit_dur = 'minutes';
%     else
%         time_unit_dur = 'seconds';
%     end
%     
%     if dur_step > days(2)
%         dur_step = days(days(dur_step));
%         time_unit_step = 'days';
%     elseif dur_step > hours(2)
%         dur_step = hours(hours(dur_step));
%         time_unit_step = 'hours';
%     elseif dur_step > minutes(2)
%         dur_step = minutes(minutes(dur_step));
%         time_unit_step = 'minutes';
%     else
%         time_unit_step = 'seconds';
%     end
%     
%     if est_dur > days(2)
%         est_dur = days(days(est_dur));
%         time_unit_est = 'days';
%     elseif est_dur > hours(2)
%         est_dur = hours(hours(est_dur));
%         time_unit_est = 'hours';
%     elseif est_dur > minutes(2)
%         est_dur = minutes(minutes(est_dur));
%         time_unit_est = 'minutes';
%     else
%         time_unit_est = 'seconds';
%     end
%     
%     if est_left > days(2)
%         est_left = days(days(est_left));
%         time_unit_left = 'days';
%     elseif est_left > hours(2)
%         est_left = hours(hours(est_left));
%         time_unit_left = 'hours';
%     elseif est_left > minutes(2)
%         est_left = minutes(minutes(est_left));
%         time_unit_left = 'minutes';
%     else
%         time_unit_left = 'seconds';
%     end
%     
% %     fprintf('%3d/%3d: %3.0f s done (%3.0fs/it), %3.0f s left of %3.0f s (%s -> %s)\n', i_step, num_steps, dur_sec, dur_sec/i_step, est_dur - dur_sec, est_dur, datestr(now, 'mm/dd HH:MM'), datestr((est_dur-dur_sec)/60/60/24+now, 'mm/dd HH:MM'));
%     fprintf('%s %3d/%3d: %s done (%s/it), %s left of %s (%s -> %s)\n', str_text, i_step, num_steps, round(dur_sec, time_unit_dur), round(dur_step, time_unit_step), round(est_left, time_unit_left), round(est_dur, time_unit_est), datestr(now, 'mm/dd HH:MM'), datestr((est_dur-dur_sec)+now, 'mm/dd HH:MM'));
% 
% end
