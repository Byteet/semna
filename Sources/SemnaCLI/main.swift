import Darwin
import SemnaCLIKit

// A closed pipe must end the process with an error, not kill it with SIGPIPE mid-write.
signal(SIGPIPE, SIG_IGN)
exit(SemnaCLI.run(Array(CommandLine.arguments.dropFirst())))
