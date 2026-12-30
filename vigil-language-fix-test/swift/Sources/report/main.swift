import Foundation
import Reports

print(try Reports(folder: URL(fileURLWithPath: "reports")).read(CommandLine.arguments[1]))
