# frozen_string_literal: true

module Mutato
  Mutation = Data.define(
    :id,
    :file,
    :subject,
    :genre,
    :line,
    :col,
    :start_line,
    :end_line,
    :outer_lines,
    :offset,
    :bytes,
    :original,
    :replacement,
    :description
  ) do
    # The span starts below a def line, which runs at load; a one-liner's is empty: uncovered.
    def self.control(subject)
      location = subject.node.location
      first = subject.line
      new(
        id: "control-#{subject.qualified.tr("/", "_")}",
        file: subject.file,
        subject:,
        genre: :control,
        line: first,
        col: 1,
        start_line: subject.endless? ? first : first + 1,
        end_line: location.end_line,
        outer_lines: nil,
        offset: location.start_offset,
        bytes: 0,
        original: "",
        replacement: "",
        description: "reinstall #{subject} unchanged"
      )
    end

    def label
      "#{file}:#{line}:#{col}: [#{genre}] #{description}"
    end

    alias_method :to_s, :label

    def listing
      "#{id}  #{label}  (#{subject})"
    end

    def span
      start_line..end_line
    end

    # What in the line map tells that a test ran these lines.
    def line_keys(lines = span)
      path = File.expand_path(file)
      keys = subject.told_by_line(lines).map { |number| "#{path}:#{number}" }
      subject.told_by_call?(lines) ? [*keys, Calls.key(path, subject.line)] : keys
    end

    def record(ids)
      {
        id:,
        label:,
        genre:,
        file:,
        line:,
        col:,
        description:,
        examples: ids.size,
        ids:,
        seconds: 0.0
      }
    end

    def apply(source)
      mutated = source.b
      mutated[offset, bytes] = replacement.b
      mutated.force_encoding(source.encoding)
    end

    def mutated_source(file_source)
      mutated = apply(file_source)
      delta = replacement.bytesize - bytes
      start, length = Extent.bytes(subject.node, file_source)
      mutated.b[start, length + delta].force_encoding(file_source.encoding)
    end
  end
  public_constant :Mutation
end
