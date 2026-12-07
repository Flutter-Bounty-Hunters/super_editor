set -e

(cd ./packages/attributed_text; dart test)
(cd ./packages/super_editor; flutter test)
(cd ./packages/super_text_layout; flutter test)
