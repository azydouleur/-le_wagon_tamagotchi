# Test data for the QCM flow (Quiz Flow & Technical Integration).
# Run with: bin/rails quiz_flow:seed_test_challenge
# Idempotent: running it twice does not duplicate the challenge.
namespace :quiz_flow do
  desc "Create a test user and a Ruby challenge with 5 questions x 4 answers (one correct per question)"
  task seed_test_challenge: :environment do
    user = User.find_or_initialize_by(email: "quiz-test@example.com")
    if user.new_record?
      user.assign_attributes(
        password: "password123",
        tama_name: "Tamatest",
        level: 1,
        xp: 0,
        satisfaction: 5,
        feeling: "happy"
      )
      user.save!
    end

    challenge = user.challenges.find_or_create_by!(category: "Ruby", level: 1) do |c|
      c.system_prompt = "You are a Ruby on Rails tutor. Help the student understand Ruby array methods."
    end

    # Each entry: [question text, [[answer text, score], ...]] with exactly one score of 1
    questions = [
      ["Which method returns a new array after transforming each element?",
       [["Each", 0], ["Map", 1], ["Find", 0], ["Select", 0]]],
      ["Which method returns only the first matching element?",
       [["Select", 0], ["Find", 1], ["Each", 0], ["Map", 0]]],
      ["Which method keeps only the elements that match a condition?",
       [["Find", 0], ["Select", 1], ["Map", 0], ["Each", 0]]],
      ["What does `numbers.each { |n| puts n }` return?",
       [["nil", 0], ["true", 0], ["The original array", 1], ["A new array", 0]]],
      ["What is the result of `[1, 2, 3].map { |n| n * 2 }`?",
       [["[1, 2, 3]", 0], ["[2, 4, 6]", 1], ["6", 0], ["nil", 0]]]
    ]

    questions.each do |content, answers|
      question = challenge.questions.find_or_create_by!(content: content)
      answers.each do |answer_content, score|
        question.answers.find_or_create_by!(content: answer_content) do |a|
          a.score = score
        end
      end
    end

    puts "Challenge ##{challenge.id} ready: #{challenge.questions.count} questions, " \
         "user #{user.email} (password: password123)"
  end
end
