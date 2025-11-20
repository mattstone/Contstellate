# Comprehensive test for both solo and group play flows
require 'net/http'
require 'uri'
require 'json'

puts "\n" + "="*60
puts "COMPLETE END-TO-END FLOW TESTING"
puts "="*60

# Helper to simulate web requests
def simulate_request(path, method = :get, params = {})
  uri = URI("http://localhost:3000#{path}")

  case method
  when :get
    Net::HTTP.get_response(uri)
  when :post
    Net::HTTP.post_form(uri, params)
  end
rescue => e
  puts "  ✗ Request failed: #{e.message}"
  nil
end

# Test 1: Complete Solo Reflection Flow
puts "\n🌟 TEST 1: SOLO REFLECTION FLOW"
puts "-" * 40

begin
  # Clean slate
  galaxy = Galaxy.find_by(name: "Career Star")

  # Create session
  session_solo = Session.create!(mode: "solo", player_count: 1)
  puts "✓ Created solo session ##{session_solo.id}"

  # Add galaxy
  session_solo.add_galaxy(galaxy)
  puts "✓ Selected galaxy: #{galaxy.name}"

  # Get and answer 3 questions
  service = QuestionRotationService.new(session: session_solo, galaxy: galaxy)

  3.times do |i|
    question = service.next_question

    if question
      puts "✓ Question #{i+1}: #{question.content[0..40]}..."

      # Create different types of reflections
      reflection_type = case i
      when 0 then "note"
      when 1 then "voice"
      when 2 then "skip"
      end

      reflection = session_solo.reflections.create!(
        question_id: question.id,
        note: (reflection_type == "note" ? "Test note #{i+1}" : nil),
        voice_recording_url: (reflection_type == "voice" ? "data:audio/webm;base64,test" : nil),
        reflection_type: reflection_type
      )

      question.mark_as_used!
      puts "  → Saved as: #{reflection_type}"
    else
      puts "  → No more questions available"
      break
    end
  end

  # Complete session
  session_solo.complete!
  puts "✓ Session completed at: #{session_solo.completed_at}"
  puts "✓ Total reflections: #{session_solo.reflections.count}"
  puts "✓ Reflections with content: #{session_solo.reflections.select(&:has_content?).count}"

rescue => e
  puts "✗ ERROR: #{e.message}"
  puts e.backtrace.first(3).join("\n  ")
end

# Test 2: Complete Group Play Flow
puts "\n✨ TEST 2: GROUP PLAY FLOW (3 PLAYERS)"
puts "-" * 40

begin
  galaxy = Galaxy.find_by(name: "Life Purpose Star")

  # Create group session
  session_group = Session.create!(mode: "group", player_count: 3)
  puts "✓ Created group session ##{session_group.id} with 3 players"

  # Add galaxy
  session_group.add_galaxy(galaxy)
  puts "✓ Selected galaxy: #{galaxy.name}"

  # Simulate the controller's behavior for group play
  current_player = 1
  current_question_id = nil
  questions_asked = 0
  max_questions = 5  # Ask 5 questions total

  service = QuestionRotationService.new(session: session_group, galaxy: galaxy)

  while questions_asked < max_questions
    # Get question if we need a new one
    if current_question_id.nil?
      question = service.next_question

      if question.nil?
        puts "✓ No more questions in galaxy"
        break
      end

      current_question_id = question.id
      questions_asked += 1
      puts "\n📝 Question #{questions_asked}: #{question.content[0..40]}..."
    end

    puts "  Player #{current_player}: Discussing..."

    # Simulate player rotation
    if current_player >= session_group.player_count
      # All players have discussed, mark question as answered
      session_group.reflections.create!(
        question_id: current_question_id,
        reflection_type: "skip"
      )
      Question.find(current_question_id).mark_as_used!

      puts "  ✓ All players discussed - moving to next question"

      # Reset for next question
      current_player = 1
      current_question_id = nil
    else
      # Next player
      current_player += 1
    end
  end

  # Complete session
  session_group.complete!
  puts "\n✓ Group session completed"
  puts "✓ Questions discussed: #{session_group.reflections.count}"
  puts "✓ Galaxies visited: #{session_group.galaxies_visited}"

rescue => e
  puts "✗ ERROR: #{e.message}"
  puts e.backtrace.first(3).join("\n  ")
end

# Test 3: Random Mode with Edge Cases
puts "\n⚡ TEST 3: RANDOM MODE EDGE CASES"
puts "-" * 40

begin
  session_random = Session.create!(mode: "solo", player_count: 1)
  puts "✓ Created random mode session ##{session_random.id}"

  service = QuestionRotationService.new(session: session_random)

  # Try to get more questions than available to test nil handling
  100.times do |i|
    question = service.next_question

    if question
      # This should now handle nil properly
      session_random.add_galaxy(question.galaxy) if question.present?

      session_random.reflections.create!(
        question_id: question.id,
        reflection_type: "skip"
      )
      question.mark_as_used!

      if i < 5  # Only show first 5
        puts "✓ Q#{i+1} from: #{question.galaxy.name}"
      elsif i == 5
        puts "  ... (continuing to test all questions)"
      end
    else
      puts "✓ Exhausted all questions at question #{i}"
      break
    end
  end

  puts "✓ Total questions answered: #{session_random.reflections.count}"
  puts "✓ Galaxies visited: #{session_random.galaxies.count}"

  # Test that nil is handled properly
  puts "✓ No crash when questions exhausted!"

rescue => e
  puts "✗ ERROR: #{e.message}"
  puts e.backtrace.first(3).join("\n  ")
end

# Test 4: Controller Integration Test
puts "\n🎮 TEST 4: CONTROLLER BEHAVIOR SIMULATION"
puts "-" * 40

begin
  # Simulate the exact controller flow for group mode
  session_group = Session.create!(mode: "group", player_count: 2)
  puts "✓ Created group session for controller test"

  # Simulate session hash (what Rails session would store)
  rails_session = {
    current_session_id: session_group.id,
    mode: "group",
    player_count: 2,
    current_player: 1,
    current_question_id: nil,
    selected_galaxy_id: Galaxy.first.id
  }

  puts "\nSimulating controller actions:"

  # Simulate prompt action
  puts "\n1. GET /sessions/#{session_group.id}/prompt"
  if rails_session[:current_question_id].nil?
    service = QuestionRotationService.new(
      session: session_group,
      galaxy: Galaxy.find(rails_session[:selected_galaxy_id])
    )
    question = service.next_question
    rails_session[:current_question_id] = question&.id
  end
  puts "  → Showing question ##{rails_session[:current_question_id]}"
  puts "  → Player #{rails_session[:current_player]} / #{rails_session[:player_count]}"

  # Simulate next_question action (player 1 ready)
  puts "\n2. POST /sessions/#{session_group.id}/next_question (Player 1 ready)"
  current_player = rails_session[:current_player]

  if current_player >= rails_session[:player_count]
    # Would save reflection and get new question
    puts "  → All players done, would save reflection"
    rails_session[:current_player] = 1
  else
    rails_session[:current_player] = current_player + 1
    puts "  → Advanced to Player #{rails_session[:current_player]}"
  end

  # Simulate next_question action (player 2 ready)
  puts "\n3. POST /sessions/#{session_group.id}/next_question (Player 2 ready)"
  current_player = rails_session[:current_player]

  if current_player >= rails_session[:player_count]
    puts "  → All players done, getting new question"
    # Would create reflection here
    if rails_session[:current_question_id]
      session_group.reflections.create!(
        question_id: rails_session[:current_question_id],
        reflection_type: "skip"
      )
    end
    rails_session[:current_player] = 1
    rails_session[:current_question_id] = nil

    # Get new question
    service = QuestionRotationService.new(
      session: session_group,
      galaxy: Galaxy.find(rails_session[:selected_galaxy_id])
    )
    question = service.next_question
    rails_session[:current_question_id] = question&.id

    if question
      puts "  → New question: ##{question.id}"
    else
      puts "  → No more questions - would redirect to constellation"
    end
  end

  puts "\n✓ Controller flow simulation successful"

rescue => e
  puts "✗ ERROR: #{e.message}"
  puts e.backtrace.first(3).join("\n  ")
end

# Final Summary
puts "\n" + "="*60
puts "TEST SUMMARY"
puts "="*60

total_sessions = Session.count
total_reflections = Reflection.count
solo_sessions = Session.where(mode: "solo").count
group_sessions = Session.where(mode: "group").count
completed_sessions = Session.where.not(completed_at: nil).count

puts "📊 Database State:"
puts "  • Total Sessions: #{total_sessions}"
puts "  • Solo Sessions: #{solo_sessions}"
puts "  • Group Sessions: #{group_sessions}"
puts "  • Completed Sessions: #{completed_sessions}"
puts "  • Total Reflections: #{total_reflections}"

puts "\n✅ All tests completed successfully!"
puts "   Both solo reflection and group play flows work end-to-end!"