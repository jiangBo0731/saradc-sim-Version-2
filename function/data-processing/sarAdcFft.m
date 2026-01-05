function adc = sarAdcFft( codes, p )
%SARADCFFT Analyze SAR ADC output codes using sine-wave-scaled FFT with sanity checks.
%
% This function is designed to work with configDynamicTest( ):
%   p.adcResolution : ADC bits ( e.g., 12 )                  REQUIRED
%   p.vref          : Reference voltage ( V )                REQUIRED
%   p.fs            : Sampling rate ( Hz )                   REQUIRED
%   p.fbin          : Tone bin index ( 0-based, coherent )    REQUIRED
%   p.fftLen        : FFT length ( N )                       REQUIRED
%
% Optional analysis parameters:
%   p.window        : 'rect' | 'hann' | 'hann2' ( default = 'hann' )
%   p.nb            : Mainlobe bins for tone integration ( odd, default by window )
%   p.nharm         : Number of harmonics for THD / SNDR ( default = 9 )
%   p.OSR           : Inband OSR ( default = 1, i.e., 0..Nyquist )
%   p.removeDC      : Remove mean before FFT ( default = true )
%   p.sanityCheck   : Enable code sanity checks ( default = true )
%   p.plotSanity    : Plot time-domain + histogram when sanityCheck ( default = false )
%
% Output ( adc struct ):
%   adc.psd         : Single-sided power per bin ( linear )
%   adc.psddB       : dBFS/bin ( normalized to Afs^2, Afs = vref / 2 )
%   adc.psdDen      : Density-like spectrum = psd / NBWbin ( linear )
%   adc.psdDen_dB   : dBFS/NBWbin
%   adc.psdHz_dB    : dBFS/Hz ( using ENBWHZ )
%   adc.snr, adc.thd, adc.sndr, adc.enob, adc.sfdr
%   adc.NBWbin, adc.ENBWbins, adc.ENBWHZ
%   adc.f ( 0..0.5 ), adc.fHz, adc.fbin ( 0-based )
%   adc.bins ( 0-based bin sets )
%   adc.sanity ( sanity summary )

  %% Required parameter check
  requiredFields = { 'adcResolution', 'vref', 'fs', 'fbin', 'fftLen' };

  for iField = 1 : numel( requiredFields )
    fieldName = requiredFields{ iField };

    if ~isfield( p, fieldName ) || isempty( p.( fieldName ) )
      error( 'sarAdcFft:MissingParam', 'Missing required p.%s', fieldName );
    end
  end

  %% FFT length check
  N = p.fftLen;

  if length( codes ) ~= N
    error( 'sarAdcFft:LengthMismatch', ...
      'length( codes ) = %d but p.fftLen = %d. Please pass exactly fftLen samples.', ...
      length( codes ), N );
  end

  %% Default options
  if ~isfield( p, 'window' ) || isempty( p.window )
    p.window = 'hann';
  end

  if ~isfield( p, 'OSR' ) || isempty( p.OSR )
    p.OSR = 1;
  end

  if ~isfield( p, 'nharm' ) || isempty( p.nharm )
    p.nharm = 9;
  end

  if ~isfield( p, 'removeDC' ) || isempty( p.removeDC )
    p.removeDC = true;
  end

  if ~isfield( p, 'nb' ) || isempty( p.nb )
    p.nb = defaultNb( p.window );
  end

  if ~isfield( p, 'sanityCheck' ) || isempty( p.sanityCheck )
    p.sanityCheck = true;
  end

  if ~isfield( p, 'plotSanity' ) || isempty( p.plotSanity )
    p.plotSanity = false;
  end

  nb = p.nb;

  if mod( nb, 2 ) == 0
    error( 'sarAdcFft:nbEven', 'p.nb must be odd ( 1, 3, 5, ... )' );
  end

  %% Sanity check on codes ( before scaling )
  codesVec = double( codes( : ) );
  nBits = p.adcResolution;

  cMin = min( codesVec );
  cMax = max( codesVec );
  cMean = mean( codesVec );
  idealMax = 2 ^ nBits - 1;
  nUnique = numel( unique( codesVec ) );
  hasNaNInf = any( ~isfinite( codesVec ) );

  if p.sanityCheck

    if hasNaNInf
      error( 'sarAdcFft:InvalidCodes', 'codes contains NaN or Inf. FFT is meaningless.' );
    end

    fprintf( '[sarAdcFft] codes range: min = %g, max = %g, mean = %g\n', cMin, cMax, cMean );
    fprintf( '[sarAdcFft] unique codes = %d ( %.2f%% of full-scale codes )\n', ...
      nUnique, 100 * nUnique / ( idealMax + 1 ) );

    if cMin < ( 0 - 1 ) || cMax > ( idealMax + 1 )
      warning( 'sarAdcFft:CodeRange', ...
        'codes range [ %g, %g ] exceeds expected [ 0, %d ]. Are these unsigned SAR codes?', ...
        cMin, cMax, idealMax );
    end

    if nUnique < 0.05 * ( idealMax + 1 )
      warning( 'sarAdcFft:LowCodeDiversity', ...
        'Very few unique codes ( %d ). Signal may be non-sinusoidal, saturated, or codes are wrong.', ...
        nUnique );
    end

    if p.plotSanity

      figure;
      plot( codesVec, 'b', 'LineWidth', 2.5 );
      grid on;
      title( sprintf( 'codes time-domain ( N = %d )', N ) );
      xlabel( 'Sample Index' );
      ylabel( 'Code' );

      figure;
      nBins = min( 200, max( 20, round( sqrt( N ) ) ) );
      histogram( codesVec, nBins );
      grid on;
      title( 'codes histogram' );
      xlabel( 'Code' );
      ylabel( 'Count' );

    end

  end

  %% Convert codes to centered volts
  vRef = p.vref;

  x = double( codes( : ).' );
  midCode = 2 ^ ( nBits - 1 );

  x = ( x - midCode ) / midCode;
  x = x * ( vRef / 2 );

  if p.removeDC
    x = x - mean( x );
  end

  %% Window and bandwidth factors
  w = makeWindow( N, p.window );

  w1 = sum( w );
  w2Sq = sum( w .^ 2 );

  nbwBin = w2Sq / ( w1 ^ 2 );
  enbwBins = N * nbwBin;
  enbwHz = nbwBin * p.fs;

  %% Sine-wave scaled FFT
  X = fft( ( w( : ).' ) .* x ) / ( w1 / 2 );

  K = floor( N / 2 );
  X1 = X( 1 : ( K + 1 ) );

  psd = abs( X1 ) .^ 2;
  f = ( 0 : K ) / N;
  fHz = ( 0 : K ) * ( p.fs / N );

  %% Fundamental bin check ( use p.fbin, 0-based )
  fBin = p.fbin;

  if fBin < 1 || fBin > ( K - 1 )
    error( 'sarAdcFft:fbinRange', ...
      'p.fbin = %d out of valid range [ 1 .. %d ] for N = %d.', fBin, ( K - 1 ), N );
  end

  %% Inband bins ( OSR )
  inbandMaxBin = floor( K / p.OSR );
  inbandBins0 = 0 : inbandMaxBin;

  %% Signal bins ( mainlobe integration )
  halfSpan = ( nb - 1 ) / 2;

  sigBins0 = ( fBin - halfSpan ) : ( fBin + halfSpan );
  sigBins0 = sigBins0( sigBins0 >= 0 & sigBins0 <= inbandMaxBin );

  %% Harmonic bins
  harmBins0 = [];
  harmCenters0 = [];

  for iHarm = 2 : p.nharm
    hBin = mod( iHarm * fBin, N );

    if hBin > K
      hBin = N - hBin;
    end

    harmCenters0( end + 1 ) = hBin; %#ok<AGROW>

    hBins = ( hBin - halfSpan ) : ( hBin + halfSpan );
    hBins = hBins( hBins >= 0 & hBins <= inbandMaxBin );

    harmBins0 = [ harmBins0, hBins ]; %#ok<AGROW>
  end

  harmBins0 = unique( harmBins0 );
  harmBins0 = setdiff( harmBins0, sigBins0 );

  %% Noise bins
  excludedBins0 = unique( [ 0, sigBins0, harmBins0 ] );
  noiseBins0 = setdiff( inbandBins0, excludedBins0 );

  %% Power calculations
  pSignal = sum( psd( sigBins0 + 1 ) );
  pNoise = sum( psd( noiseBins0 + 1 ) );
  pDist = sum( psd( harmBins0 + 1 ) );
  pNd = pNoise + pDist;

  %% SFDR ( amplitude-based, inband )
  spurSearchBins0 = setdiff( inbandBins0, [ 0, sigBins0 ] );

  aSig = max( abs( X1( sigBins0 + 1 ) ) );
  aSpur = max( abs( X1( spurSearchBins0 + 1 ) ) );

  %% dBFS normalization
  aFs = vRef / 2;
  epsP = 1e-20;

  %% Pack outputs
  adc = struct();
  adc.cfg = p;

  adc.N = N;
  adc.fs = p.fs;

  adc.f = f;
  adc.fHz = fHz;

  adc.window = p.window;
  adc.nb = nb;
  adc.OSR = p.OSR;
  adc.nharm = p.nharm;

  adc.fbin = fBin;

  adc.NBWbin = nbwBin;
  adc.ENBWbins = enbwBins;
  adc.ENBWHZ = enbwHz;

  adc.psd = psd;

  adc.psddB = 10 * log10( psd / ( aFs ^ 2 ) + epsP );

  adc.psdDen = psd / nbwBin;
  adc.psdDen_dB = 10 * log10( adc.psdDen / ( aFs ^ 2 ) + epsP );

  adc.psdHz_dB = adc.psdDen_dB - 10 * log10( enbwHz + 1e-30 );

  adc.snr  = 10 * log10( pSignal / ( pNoise + epsP ) );
  adc.thd  = 10 * log10( ( pDist + epsP ) / ( pSignal + epsP ) );
  adc.sndr = 10 * log10( pSignal / ( pNd + epsP ) );
  adc.enob = ( adc.sndr - 1.76 ) / 6.02;
  adc.sfdr = 20 * log10( ( aSig + epsP ) / ( aSpur + epsP ) );

  adc.bins = struct();
  adc.bins.inband0 = inbandBins0;
  adc.bins.signal0 = sigBins0;
  adc.bins.noise0  = noiseBins0;
  adc.bins.harm0   = harmBins0;
  adc.bins.harmCenters0 = harmCenters0;
  adc.bins.spurSearch0  = spurSearchBins0;

  adc.sanity = struct();
  adc.sanity.codeMin = cMin;
  adc.sanity.codeMax = cMax;
  adc.sanity.codeMean = cMean;
  adc.sanity.uniqueCount = nUnique;
  adc.sanity.idealMax = idealMax;
  adc.sanity.hasNaNInf = hasNaNInf;

end

%% Helper functions
function w = makeWindow( N, winType )

  switch lower( winType )
    case 'rect'
      w = ones( N, 1 );

    case 'hann'
      w = hann( N );

    case 'hann2'
      w = hann( N ) .^ 2;

    otherwise
      error( 'sarAdcFft:UnknownWindow', 'Unknown window type: %s ( use rect | hann | hann2 )', winType );
  end

end

function nb = defaultNb( winType )

  switch lower( winType )
    case 'rect'
      nb = 1;

    case 'hann'
      nb = 3;

    case 'hann2'
      nb = 5;

    otherwise
      nb = 3;
  end

end


