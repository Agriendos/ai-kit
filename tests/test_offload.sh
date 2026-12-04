#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
OFF="$here/../skills/offload/scripts/offload.sh"
export AIKIT_DRY_RUN=1 AIKIT_CONFIG=$HOME/none GEMINI_API_KEY=k
unset FALLBACK_URL FALLBACK_KIND FALLBACK_PRIVATE_OK AIKIT_FAKE_FAIL
SECRET='OPENAI_API_KEY=sk-abcdefghijklmnopqrstuvwxyz123456'

run() { out=$("$@" 2>"$HOME/err"); rc=$?; err=$(cat "$HOME/err"); }

test_private_flag_refuses_gemini() {
  run bash "$OFF" --private gemini "hi" </dev/null
  assert_eq 5 "$rc" rc; assert_contains "$err" "offload: refused" msg
}
test_scan_blocks_key() {
  run bash "$OFF" gemini "summarise" <<<"$SECRET"
  assert_eq 5 "$rc" rc
}
test_force_public_overrides() {
  run bash "$OFF" --force-public gemini "summarise" <<<"$SECRET"
  assert_eq 0 "$rc" rc; assert_contains "$err" "offload: warning" warn
  assert_contains "$out" "provider=gemini" provider
}
test_private_goes_to_ok_fallback() {
  FALLBACK_KIND=local FALLBACK_URL=http://x FALLBACK_PRIVATE_OK=y run bash "$OFF" --private auto "hi" </dev/null
  assert_eq 0 "$rc" rc; assert_contains "$out" "provider=fallback" provider
  FALLBACK_KIND=local FALLBACK_URL=http://x FALLBACK_PRIVATE_OK=n run bash "$OFF" --private auto "hi" </dev/null
  assert_eq 5 "$rc" "not ok"
}
test_auto_falls_through() {
  AIKIT_FAKE_FAIL=gemini FALLBACK_KIND=local FALLBACK_URL=http://x run bash "$OFF" auto "hi" </dev/null
  assert_eq 0 "$rc" rc; assert_contains "$out" "provider=fallback" provider
}
test_auto_nothing_configured() {
  GEMINI_API_KEY= run bash "$OFF" auto "hi" </dev/null
  assert_eq 3 "$rc" rc
}
test_large_context() {
  head -c 2000000 /dev/zero | tr '\0' 'a' > "$HOME/big"
  run bash "$OFF" gemini "hi" < "$HOME/big"
  assert_eq 0 "$rc" rc
  [ "${#out}" -gt 2000000 ] || _fail "payload too short: ${#out}"
}
test_env_beats_config() {
  printf 'GEMINI_API_KEY=cfg\nFALLBACK_URL=http://cfg\nFALLBACK_KIND=local\n' > "$HOME/cfg"
  AIKIT_CONFIG="$HOME/cfg" AIKIT_FAKE_FAIL=gemini run bash "$OFF" auto "hi" </dev/null
  assert_contains "$out" "provider=fallback" cfg-used
  AIKIT_CONFIG="$HOME/cfg" GEMINI_API_KEY= run bash "$OFF" gemini "hi" </dev/null
  assert_eq 3 "$rc" "empty env wins"
}
test_usage() {
  run bash "$OFF" </dev/null; assert_eq 2 "$rc" rc
}

test_trailing_flag_is_usage_error() {
  run bash "$OFF" gemini "x" --private </dev/null
  assert_eq 2 "$rc" rc
}

# Fake server: GET/POST on port $1 replies with status $2 and body $3.
serve() {
  command -v python3 >/dev/null || return 1
  python3 -I -c '
import http.server,sys
port,code,body=int(sys.argv[1]),int(sys.argv[2]),sys.argv[3].encode()
class H(http.server.BaseHTTPRequestHandler):
    def do_POST(s):
        s.rfile.read(int(s.headers["Content-Length"]))
        s.send_response(code);s.send_header("Content-Length",str(len(body)));s.end_headers();s.wfile.write(body)
    def log_message(*a): pass
http.server.HTTPServer(("127.0.0.1",port),H).serve_forever()' "$@" &
  SRV=$!; sleep 1
}

test_gemini_non_json_is_exit_4() {
  serve 18101 502 '<html>bad gateway</html>' || return 0
  AIKIT_DRY_RUN= AIKIT_GEMINI_URL=http://127.0.0.1:18101 run bash "$OFF" gemini "hi" </dev/null
  kill $SRV; wait $SRV 2>/dev/null
  assert_eq 4 "$rc" rc; assert_contains "$err" "offload: Gemini" msg
}

test_fallback_http_401_is_exit_4() {
  serve 18102 401 '{"error":{"message":"bad key"}}' || return 0
  AIKIT_DRY_RUN= FALLBACK_KIND=api FALLBACK_URL=http://127.0.0.1:18102 run bash "$OFF" fallback "hi" </dev/null
  kill $SRV; wait $SRV 2>/dev/null
  assert_eq 4 "$rc" rc; assert_contains "$err" "bad key" msg
}

test_scan_patterns() {
  local s
  for s in 'key sk_live_abcdef' 'password: hunter2' 'token=abc123' 'export API_KEY=abc' 'AWS_SECRET_ACCESS_KEY: x' \
    'aws_secret_access_key = y' 'Authorization: Bearer abcdefghijklmnopqrstuvwx' 'jwt eyJhbGciOiJIUzI1NiJ9.e30.x' 'ssh-rsa AAAAB3NzaC1yc2E'; do
    run bash "$OFF" gemini "summarise" <<<"$s"
    assert_eq 5 "$rc" "should refuse: $s"
  done
  for s in 'the password field is required' 'a token bucket limits rate' 'secret santa is fun'; do
    run bash "$OFF" gemini "summarise" <<<"$s"
    assert_eq 0 "$rc" "should pass: $s"
  done
}

test_fallback_error_hides_url_credentials() {
  AIKIT_DRY_RUN= FALLBACK_KIND=api FALLBACK_URL=http://bob:hunter9@127.0.0.1:1 run bash "$OFF" fallback "hi" </dev/null
  assert_eq 3 "$rc" rc; assert_not_contains "$err" hunter9 "credentials leaked"; assert_contains "$err" "127.0.0.1:1" host
}

run_tests
