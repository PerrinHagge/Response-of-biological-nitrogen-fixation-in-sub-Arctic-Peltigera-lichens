clear;
clc;

% Import data
opts1 = detectImportOptions('Jan 14.xlsx');
opts1.SelectedVariableNames = [2, 18]; % Select Time and C2H4
[Time, C2H4] = readvars('Jan 14.xlsx', opts1);

% Define inclusion and exclusion ranges (fractions of a day)
inclusion_ranges = [0.537060520833333, 0.641076956018519]; %Jan 14b - 3rd Temperature

exclusion_ranges = [0, 0]; % No exclusions

% Initialize masks
include_mask = false(size(Time));
exclude_mask = false(size(Time));

% Apply inclusion ranges
for i = 1:size(inclusion_ranges, 1)
    include_mask = include_mask | (Time >= inclusion_ranges(i, 1) & Time <= inclusion_ranges(i, 2));
end

% Apply exclusion ranges
for i = 1:size(exclusion_ranges, 1)
    exclude_mask = exclude_mask | (Time >= exclusion_ranges(i, 1) & Time <= exclusion_ranges(i, 2));
end

final_mask = include_mask & ~exclude_mask;

% Filter data
Time_filtered = Time(final_mask);
C2H4_filtered = C2H4(final_mask);

% --- LOESS Smoothing and Slope Estimation (ppb(v)/day) ---

% Apply LOESS smoothing (adjust span if needed)
smoothed_C2H4 = smooth(Time_filtered, C2H4_filtered, 0.05, 'loess');

% Calculate numerical derivative (slope)
dt = diff(Time_filtered);                         % Time step in days
dC2H4 = diff(smoothed_C2H4);                      % Change in C2H4
slopes_loess = dC2H4 ./ dt;                       % Slope in ppb(v)/day
time_midpoints = Time_filtered(1:end-1) + dt / 2; % Midpoint times for slopes

% --- Accurate Leak Correction ---
k_hr = 0.00556;              % hr^-1
k_day = k_hr * 24;           % Convert to day^-1

% Interpolate LOESS-smoothed C2H4 at midpoint times
C_midpoints = interp1(Time_filtered, smoothed_C2H4, time_midpoints, 'linear');

% Apply the corrected production rate equation
slopes_corrected = slopes_loess + k_day * C_midpoints;
slope_correction_amount = slopes_corrected - slopes_loess;

% --- Plotting ---

figure;

% Subplot 1: Original and smoothed C2H4 data
subplot(3, 1, 1);
plot(Time, C2H4, 'o-', 'LineWidth', 1.5, 'DisplayName', 'Raw C2H4 Data');
hold on;
plot(Time(~include_mask), C2H4(~include_mask), 'bo', 'DisplayName', 'Excluded (Outside Inclusion)');
plot(Time(exclude_mask), C2H4(exclude_mask), 'rx', 'DisplayName', 'Excluded (Exclusion Range)');
plot(Time_filtered, smoothed_C2H4, 'k-', 'LineWidth', 2, 'DisplayName', 'LOESS Smoothed');
hold off;
xlabel('Time (Fraction of Day)', 'FontSize', 14, 'FontWeight', 'bold');
ylabel('C2H4 (ppb(v))', 'FontSize', 14, 'FontWeight', 'bold');
title('C2H4 Concentration with LOESS Smoothing', 'FontSize', 16, 'FontWeight', 'bold');
legend('show');
grid on;
ax1 = gca;
ax1.FontSize = 12;
ax1.FontWeight = 'bold';

% Subplot 2: Raw vs Leak-Corrected Slopes
subplot(3, 1, 2);
plot(time_midpoints, slopes_loess, 'o-', 'MarkerSize', 4, 'Color', [0.8 0 0], 'DisplayName', 'Uncorrected Slope');
hold on;
plot(time_midpoints, slopes_corrected, '.-', 'Color', [0 0.5 0], 'DisplayName', 'Leak-Corrected Slope');
xlabel('Time (Fraction of Day)', 'FontSize', 14, 'FontWeight', 'bold');
ylabel('Rate (ppb(v)/day)', 'FontSize', 14, 'FontWeight', 'bold');
title('Ethylene Production Rate: Uncorrected vs. Leak-Corrected', 'FontSize', 16, 'FontWeight', 'bold');
legend('show');
grid on;
ax2 = gca;
ax2.FontSize = 12;
ax2.FontWeight = 'bold';

% Subplot 3: Zoom on corrected slope
subplot(3, 1, 3);
plot(time_midpoints, slopes_corrected, '.', 'Color', [0.1, 0.6, 0.2]);
xlabel('Time (Fraction of Day)', 'FontSize', 14, 'FontWeight', 'bold');
ylabel('Corrected Rate (ppb(v)/day)', 'FontSize', 14, 'FontWeight', 'bold');
title('Zoomed View: Leak-Corrected Ethylene Production', 'FontSize', 16, 'FontWeight', 'bold');
grid on;
ax3 = gca;
ax3.FontSize = 12;
ax3.FontWeight = 'bold';

% --- Export to Workspace ---
assignin('base', 'time_continuous', time_midpoints);
assignin('base', 'slopes_loess', slopes_loess);
assignin('base', 'slopes_corrected', slopes_corrected);
assignin('base', 'C_midpoints', C_midpoints);
assignin('base', 'smoothed_C2H4', smoothed_C2H4);
assignin('base', 'Time_filtered', Time_filtered);
assignin('base', 'C2H4_filtered', C2H4_filtered);
assignin('base', 'slope_correction_amount', slope_correction_amount);

