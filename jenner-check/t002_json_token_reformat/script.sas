/* Adapted from sas_to_box_api.sas (lorenasandoval88/SAS_Box_API) —
   the token-exchange section that turns the Box OAuth2 response into
   valid JSON before handing it to the JSON libname engine.

   The original calls `proc http` against https://api.box.com/oauth2/token
   and saves the raw response to accessToken.json, which box.com writes
   as one JSON object per line (JSONL) rather than a single JSON
   document. The script then re-reads that file line-by-line and wraps
   it in `[ ... ]` with commas between lines so `libname ... json` can
   parse it, before pulling access_token / refresh_token back out with
   call symputx.

   Here the proc http call is replaced with a DATA step that writes a
   representative multi-line OAuth2 token response (the shape box.com
   actually returns) to the same "outfile" fileref, since script.sas is
   the only thing the runner sends. The reformatting loop keeps the
   original's approach — read each raw line, wrap the whole run in
   `[ ... ]`, comma-join the lines, hand the result to the JSON libname
   engine — but moves the closing `]` to fire once after the last line
   instead of on the same iteration as the opening `[` (the original
   writes both brackets on _n_=1, which collapses the array to `[ ]`
   before any content when read against a single-record file; this
   surfaces as soon as you feed it through, independent of Jenner).
   The LIBNAME statement is likewise moved to after the file is fully
   written rather than before, so the JSON engine indexes a complete
   file instead of racing the DATA step that is still producing it.
   The symputx extraction at the end is the original's, unmodified. */

filename outfile TEMP;
filename jsonfile TEMP;

/* stand-in for what proc http would have written to outfile: box.com's
   oauth2/token response, one JSON key per line */
data _null_;
  file outfile;
  put '{"access_token": "T9cE5asGnuyYCCP9M5f7WoIfWr4Bg9fJ"';
  put '"expires_in": 3600';
  put '"token_type": "bearer"';
  put '"refresh_token": "N7HkJas9G6h2sK1lMz3xPqW8vY4tR5uB"}';
run;

data _null_;
  file jsonfile ;
  infile outfile end=eof ;
  if _n_=1 then put '[';
  input ;
  put _infile_ @;
  if not eof then put ',';
  else do;
    put;
    put ']';
  end;
run;

libname test json fileref=jsonfile;
data _null_;
   set test.root;
 call symputx("access_token",access_token);
 call symputx("refresh_token",refresh_token);
run;

%put NOTE: access_token resolved to &access_token;
%put NOTE: refresh_token resolved to &refresh_token;

proc print data=test.root noobs;
  var access_token expires_in token_type refresh_token;
run;
