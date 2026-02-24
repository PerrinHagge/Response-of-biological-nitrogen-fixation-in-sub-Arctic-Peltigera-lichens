clear;
clc;

% Provide the file path of the Excel file
%file_path = 'Light.xlsx';
file_path = 'Temperature.xlsx';

% Specify the sheet name (change this to use a different sheet)
sheet_name = 'Jan 14b'; % 3rd Temperature Sheet

% Read the Excel file from the specified sheet
data = readtable(file_path, 'Sheet', sheet_name);

% Extract required variables
T_C = data.Temperature;      % Temperature in Celsius
b = data.bC2H4;              % Background C2H4
m = data.fC2H4;              % Fixation C2H4 (equivalent to slope)
dry_w = data.Dry_Weight;     % Dry weight in grams
Time_N_dw = data.Time_N_dw;  % Time for N_dw measurements
Time_Temperature = data.Time_Temperature;  % Time for Temperature measurements

% Constants
P = 1;                       % Pressure (atm)
Vc = 0.5674;                 % Chamber Volume (L)
R = 0.0821;                  % Gas constant (L·atm·mol⁻¹·K⁻¹)
Ratio = 3;                   % C2H4:N2 ratio

% Find the closest Time_Temperature to the first Time_N_dw value
target_time = Time_N_dw(1);  % First N_dw time point
[~, idx_closest] = min(abs(Time_Temperature - target_time));  % Closest Temperature time

% Use the corresponding Temperature value for all calculations
T_C_fixed = T_C(idx_closest);    % Temperature in Celsius
T_K_fixed = T_C_fixed + 273.15;  % Temperature in Kelvin

% Absolute uncertainties
rel_err_m = 0.03;            % 3% relative uncertainty in m
rel_err_b = 0.03;            % 3% relative uncertainty in b
delta_Vc = 0.01135;          % Absolute uncertainty in Vc (L)
delta_T = 0.5;               % Absolute uncertainty in T (K)
delta_dry_w = 0.001;         % Absolute uncertainty in dry weight (g)
rel_err_P = 0.007;           % 0.7% relative uncertainty in P

% Preallocate output
N_dw = zeros(size(m));
delta_N_dw = zeros(size(m));

% Loop through each row of data
for i = 1:length(m)
    m_i = m(i);
    b_i = b(i);
    dw_i = dry_w(i);
    T_i = T_K_fixed;  % <<<< Using fixed temperature for all rows!

    % Set b to 0 if it's negative
    if b_i < 0
        b_i = 0;
    end

    % Set N_dw and uncertainty to 0 if invalid m
    if m_i < b_i || m_i < 0
        N_dw(i) = 0;
        delta_N_dw(i) = 0;
    else
        % Calculate N_dw
        num = (m_i - b_i) * Vc * P;
        denom = R * T_i * Ratio * dw_i;
        N_dw(i) = (1/12) * num / denom;

        % Relative uncertainty in (m - b)
        delta_m = rel_err_m * m_i;
        delta_b = rel_err_b * b_i;
        rel_err_mb = sqrt(delta_m^2 + delta_b^2) / abs(m_i - b_i);

        % Relative errors for other terms
        rel_err_Vc = delta_Vc / Vc;
        rel_err_T = delta_T / T_i;
        rel_err_dw = delta_dry_w / dw_i;

        % Total relative uncertainty in N_dw (including P)
        rel_err_N_dw = sqrt(rel_err_mb^2 + rel_err_Vc^2 + ...
                            rel_err_T^2 + rel_err_dw^2 + rel_err_P^2);

        % Absolute uncertainty
        delta_N_dw(i) = N_dw(i) * rel_err_N_dw;
    end
end

% Store results back in the table
data.N_dw = N_dw;
data.delta_N_dw = delta_N_dw;

% Optional: save to a new file
writetable(data, 'Lichens_N_dw.xlsx');
